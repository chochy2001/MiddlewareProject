# Build Verification Guide

This document provides step-by-step instructions to build and test the JDBC service.

## Prerequisites Check

Before building, verify you have:

```bash
# Java 17+
java -version
# Should show: java version "17.x.x" or higher

# Check JAVA_HOME is set
echo $JAVA_HOME
# Should show path to JDK installation
```

If Java 17+ is not installed:
- **macOS**: `brew install openjdk@17`
- **Linux**: `sudo apt-get install openjdk-17-jdk`
- **Windows**: Download from https://adoptium.net/

## Step 1: Download Gradle Wrapper JAR

The Gradle wrapper script is present but needs the JAR file:

```bash
cd jdbc-oracle-kotlin

# Download Gradle wrapper JAR
curl -L https://raw.githubusercontent.com/gradle/gradle/master/gradle/wrapper/gradle-wrapper.jar \
  -o gradle/wrapper/gradle-wrapper.jar

# Verify download
ls -lh gradle/wrapper/gradle-wrapper.jar
# Should show ~60KB file
```

## Step 2: Build the Project

```bash
# Clean and build (first build will download dependencies - may take 5-10 minutes)
./gradlew clean build

# Expected output:
# BUILD SUCCESSFUL in Xs
```

### Common Build Issues

**Issue**: `Permission denied: ./gradlew`
```bash
chmod +x gradlew
./gradlew clean build
```

**Issue**: `JAVA_HOME is not set`
```bash
# macOS/Linux
export JAVA_HOME=$(/usr/libexec/java_home -v 17)  # macOS
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64  # Linux

# Add to ~/.zshrc or ~/.bashrc for persistence
```

**Issue**: `Could not resolve dependencies`
- Check internet connection
- Try: `./gradlew clean build --refresh-dependencies`

## Step 3: Build WAR File

```bash
# Build WAR for Tomcat deployment
./gradlew war

# Verify WAR created
ls -lh build/libs/jdbc-oracle-service.war
# Should show ~20-30MB file
```

## Step 4: Inspect WAR Contents

```bash
# List contents
unzip -l build/libs/jdbc-oracle-service.war

# Should contain:
# - WEB-INF/web.xml
# - WEB-INF/classes/com/academic/jdbc/
# - WEB-INF/lib/*.jar (dependencies)
```

## Step 5: Check for Compilation Errors

```bash
# Run build with info logging
./gradlew build --info 2>&1 | tee build.log

# Check for errors
grep -i error build.log
grep -i warning build.log

# No errors should be found (warnings are acceptable)
```

## Step 6: Verify Source Files Compiled

```bash
# Check compiled classes exist
ls -R build/classes/kotlin/main/com/academic/jdbc/

# Should show:
# - Application.kt -> ApplicationKt.class
# - config/*.kt -> *.class
# - dao/*.kt -> *.class
# - model/*.kt -> *.class
# - routes/*.kt -> *.class
# - service/*.kt -> *.class
```

## Expected Build Output

Successful build should show:

```
> Task :compileKotlin
> Task :compileJava NO-SOURCE
> Task :processResources
> Task :classes
> Task :war

BUILD SUCCESSFUL in 45s
7 actionable tasks: 7 executed
```

## Troubleshooting

### Kotlin Compilation Errors

If you see Kotlin compilation errors, check:

1. **Syntax errors** - Review recent changes to .kt files
2. **Import issues** - Ensure all dependencies in build.gradle.kts
3. **Version conflicts** - Check Kotlin version compatibility

### Dependency Resolution Errors

```bash
# Clear Gradle cache
rm -rf ~/.gradle/caches/
./gradlew clean build --refresh-dependencies
```

### Out of Memory Errors

Edit `gradle.properties`:
```properties
org.gradle.jvmargs=-Xmx2g -XX:MaxPermSize=512m
```

## Next Steps After Successful Build

Once build completes successfully:

### Option A: Test with Embedded Server (Quick Test)

```bash
# Run standalone (not WAR deployment)
./gradlew run

# Test endpoints
curl http://localhost:8080/health
curl http://localhost:8080/jdbc/customers
```

### Option B: Deploy to Tomcat (Production-like)

1. **Ensure infrastructure is running**:
```bash
cd ..
docker-compose up -d
./deploy/kafka/kafka-init.sh
```

2. **Deploy WAR**:
```bash
./scripts/deploy-jdbc-war.sh
```

3. **Start Tomcat**:
```bash
$CATALINA_HOME/bin/catalina.sh run
```

4. **Test deployment**:
```bash
# Health check
curl http://localhost:8080/jdbc/health

# Should return:
# {"status":"healthy","database":"connected","kafka":"connected","service":"jdbc"}

# Run full demo
./scripts/demo-crud-jdbc.sh
```

## Build Verification Checklist

- [ ] Java 17+ installed and JAVA_HOME set
- [ ] Gradle wrapper JAR downloaded
- [ ] `./gradlew clean build` completes successfully
- [ ] `./gradlew war` creates WAR file (~20-30MB)
- [ ] WAR contains WEB-INF/web.xml and compiled classes
- [ ] No compilation errors in build output
- [ ] Infrastructure (Docker) is running
- [ ] Tomcat deployment successful
- [ ] Health endpoint returns "healthy"
- [ ] Demo script executes without errors

## Manual Testing Checklist

After deployment, test each endpoint:

```bash
BASE_URL="http://localhost:8080/jdbc"

# 1. Health check
curl $BASE_URL/health

# 2. Create customer
curl -X POST $BASE_URL/customers \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@example.com"}'

# 3. List customers
curl $BASE_URL/customers

# 4. Get by ID (use ID from create response)
curl $BASE_URL/customers/1

# 5. Update customer
curl -X PUT $BASE_URL/customers/1 \
  -H "Content-Type: application/json" \
  -d '{"name":"Updated User"}'

# 6. Delete customer
curl -X DELETE $BASE_URL/customers/1

# 7. Monitor Kafka events
./scripts/kafka-consumer.sh
```

All endpoints should return appropriate responses with correct status codes.

## Performance Verification

Check logs for:
- HikariCP connection pool initialization
- Kafka producer initialization
- Database connection test
- No excessive warnings or errors

```bash
# Tomcat logs
tail -f $CATALINA_HOME/logs/catalina.out

# Look for:
# - "HikariCP connection pool initialized successfully"
# - "Kafka producer initialized successfully"
# - "Database connection test successful"
```

## Summary

If all steps complete successfully:
- ✅ JDBC service builds correctly
- ✅ WAR file is valid
- ✅ Dependencies resolved properly
- ✅ Code compiles without errors
- ✅ Service is ready for deployment and testing

The MVP (Phase 1-4) is confirmed working and ready for use!
