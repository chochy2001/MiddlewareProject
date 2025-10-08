"""
Kafka service for event publishing
"""
import os
import logging
from datetime import datetime
from typing import Optional

from app.config.kafka import KafkaConfig
from app.models.customer import Customer, CustomerEvent

logger = logging.getLogger(__name__)


class KafkaService:
    """Service for publishing events to Kafka"""

    @staticmethod
    def publish_customer_created(customer: Customer) -> bool:
        """Publish customer created event"""
        try:
            event = CustomerEvent(
                event_type="CREATE",
                customer_id=customer.id,
                customer_data={
                    "id": customer.id,
                    "name": customer.name,
                    "email": customer.email,
                    "created_at": customer.created_at.isoformat()
                },
                timestamp=datetime.utcnow(),
                source="odbc-service"
            )

            topic = os.getenv("KAFKA_TOPIC", "crud-events")
            key = f"customer-{customer.id}"

            success = KafkaConfig.send_event(
                topic=topic,
                key=key,
                value=event.dict()
            )

            if success:
                logger.info(f"Published CREATE event for customer {customer.id}")
            else:
                logger.error(f"Failed to publish CREATE event for customer {customer.id}")

            return success

        except Exception as e:
            logger.error(f"Error publishing customer created event: {e}")
            return False

    @staticmethod
    def publish_customer_updated(customer: Customer) -> bool:
        """Publish customer updated event"""
        try:
            event = CustomerEvent(
                event_type="UPDATE",
                customer_id=customer.id,
                customer_data={
                    "id": customer.id,
                    "name": customer.name,
                    "email": customer.email,
                    "created_at": customer.created_at.isoformat()
                },
                timestamp=datetime.utcnow(),
                source="odbc-service"
            )

            topic = os.getenv("KAFKA_TOPIC", "crud-events")
            key = f"customer-{customer.id}"

            success = KafkaConfig.send_event(
                topic=topic,
                key=key,
                value=event.dict()
            )

            if success:
                logger.info(f"Published UPDATE event for customer {customer.id}")
            else:
                logger.error(f"Failed to publish UPDATE event for customer {customer.id}")

            return success

        except Exception as e:
            logger.error(f"Error publishing customer updated event: {e}")
            return False

    @staticmethod
    def publish_customer_deleted(customer_id: int) -> bool:
        """Publish customer deleted event"""
        try:
            event = CustomerEvent(
                event_type="DELETE",
                customer_id=customer_id,
                customer_data=None,
                timestamp=datetime.utcnow(),
                source="odbc-service"
            )

            topic = os.getenv("KAFKA_TOPIC", "crud-events")
            key = f"customer-{customer_id}"

            success = KafkaConfig.send_event(
                topic=topic,
                key=key,
                value=event.dict()
            )

            if success:
                logger.info(f"Published DELETE event for customer {customer_id}")
            else:
                logger.error(f"Failed to publish DELETE event for customer {customer_id}")

            return success

        except Exception as e:
            logger.error(f"Error publishing customer deleted event: {e}")
            return False
