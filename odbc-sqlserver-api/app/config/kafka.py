"""
Kafka configuration for event publishing
"""
import os
import logging
from typing import Optional
from kafka import KafkaProducer
from kafka.errors import KafkaError
from dotenv import load_dotenv
import json

# Load environment variables
load_dotenv()

logger = logging.getLogger(__name__)


class KafkaConfig:
    """Kafka configuration and producer management"""

    _producer: Optional[KafkaProducer] = None

    @classmethod
    def get_producer(cls) -> KafkaProducer:
        """Get or create Kafka producer"""
        if cls._producer is None:
            try:
                bootstrap_servers = os.getenv("KAFKA_BOOTSTRAP_SERVERS", "localhost:9092")
                logger.info(f"Creating Kafka producer with servers: {bootstrap_servers}")

                cls._producer = KafkaProducer(
                    bootstrap_servers=bootstrap_servers.split(","),
                    value_serializer=lambda v: json.dumps(v).encode("utf-8"),
                    key_serializer=lambda k: str(k).encode("utf-8") if k else None,
                    acks='all',
                    retries=3,
                    max_in_flight_requests_per_connection=1,
                )

                logger.info("Kafka producer created successfully")
            except Exception as e:
                logger.error(f"Failed to create Kafka producer: {e}")
                raise

        return cls._producer

    @classmethod
    def close_producer(cls):
        """Close Kafka producer"""
        if cls._producer:
            cls._producer.close()
            logger.info("Kafka producer closed")
            cls._producer = None

    @classmethod
    def send_event(cls, topic: str, key: Optional[str], value: dict) -> bool:
        """
        Send event to Kafka topic

        Args:
            topic: Kafka topic name
            key: Message key (optional)
            value: Message value (dict)

        Returns:
            bool: True if successful, False otherwise
        """
        try:
            producer = cls.get_producer()
            future = producer.send(topic, key=key, value=value)

            # Block until message is sent or timeout
            record_metadata = future.get(timeout=10)

            logger.info(
                f"Event sent successfully - Topic: {record_metadata.topic}, "
                f"Partition: {record_metadata.partition}, "
                f"Offset: {record_metadata.offset}"
            )
            return True

        except KafkaError as e:
            logger.error(f"Failed to send Kafka event: {e}")
            return False
        except Exception as e:
            logger.error(f"Unexpected error sending Kafka event: {e}")
            return False
