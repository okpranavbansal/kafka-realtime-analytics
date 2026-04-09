#!/usr/bin/env bash
# Create Kafka topics for the clickstream analytics pipeline
# Run after docker compose is healthy

set -euo pipefail

BOOTSTRAP="${KAFKA_BOOTSTRAP_SERVERS:-localhost:9092}"

echo "Creating Kafka topics on $BOOTSTRAP..."

# Main clickstream topic — 12 partitions for parallelism
# Pinot creates one consumer per partition (each becomes a realtime segment)
docker compose exec kafka kafka-topics \
  --bootstrap-server localhost:9092 \
  --create \
  --topic user-clickstream \
  --partitions 12 \
  --replication-factor 1 \
  --config retention.ms=604800000 \
  --config cleanup.policy=delete \
  --config max.message.bytes=1048576 \
  --if-not-exists

# Dead letter topic for malformed events
docker compose exec kafka kafka-topics \
  --bootstrap-server localhost:9092 \
  --create \
  --topic user-clickstream.dlq \
  --partitions 1 \
  --replication-factor 1 \
  --config retention.ms=2592000000 \
  --if-not-exists

echo ""
echo "Topics created:"
docker compose exec kafka kafka-topics \
  --bootstrap-server localhost:9092 \
  --list
