# Demo Walkthrough

This guide walks through the full end-to-end demo of the Kafka Real-time Analytics stack.  
By the end, you'll see live click events flowing from a Kafka producer → Apache Pinot → Apache Superset dashboard.

---

## Prerequisites

- Docker and Docker Compose
- Python 3.9+
- `curl` and `jq`

---

## Step 1: Start the Stack

```bash
git clone https://github.com/okpranavbansal/kafka-realtime-analytics.git
cd kafka-realtime-analytics

# Start all services (Kafka, Zookeeper, Pinot Controller, Pinot Server, Pinot Broker, Superset)
docker compose up -d

# Wait for all services to be healthy (~2-3 minutes)
docker compose ps
```

Expected output: all 6 containers in `Up (healthy)` state.

---

## Step 2: Create Kafka Topics and Pinot Tables

```bash
# Create Kafka topics
bash kafka/topics.sh

# Verify topics exist
docker compose exec kafka kafka-topics --bootstrap-server localhost:9092 --list
# Expected: user-clickstream, user-clickstream.dlq

# Create Pinot schema and table
bash pinot/create-tables.sh

# Verify table exists
curl -s http://localhost:9000/tables | jq .
# Expected: {"tables":["clickstream_REALTIME"]}
```

---

## Step 3: Initialize Superset

```bash
docker compose exec superset bash /superset-init.sh
```

Open [http://localhost:8088](http://localhost:8088) and log in with `admin / admin`.

---

## Step 4: Start the Event Producer

The producer generates synthetic click events at ~10 events/second.

```bash
cd producer
pip install -r requirements.txt

# Start producing events (runs until Ctrl+C)
python app.py

# Or run at higher rate:
python app.py --eps 100
```

You should see output like:
```
Producing to user-clickstream at localhost:9092
Rate: 10.0 events/sec | Duration: 60s (0=forever)
Press Ctrl+C to stop

  100 events | 10.0 eps | 10.0s elapsed
  200 events | 10.0 eps | 20.0s elapsed
```

---

## Step 5: View Real-time Data in Pinot

Open the Pinot Query Console at [http://localhost:9000](http://localhost:9000).

Run these queries to verify data is flowing:

```sql
-- Total events ingested
SELECT COUNT(*) FROM clickstream;

-- Events in the last 5 minutes
SELECT COUNT(*) FROM clickstream
WHERE timestamp > ago('PT5M');

-- Top pages by click count
SELECT pageUrl, COUNT(*) AS clicks
FROM clickstream
WHERE eventType = 'click'
GROUP BY pageUrl
ORDER BY clicks DESC
LIMIT 10;

-- Active users in the last minute
SELECT COUNT(DISTINCT userId) AS active_users
FROM clickstream
WHERE timestamp > ago('PT1M');
```

---

## Step 6: View the Superset Dashboard

1. Open [http://localhost:8088](http://localhost:8088)
2. Go to **Dashboards** → **Clickstream Real-time Overview**
3. The dashboard auto-refreshes every 30 seconds

**What you'll see:**
- Big number tiles: total events, active users, and events/sec in the last minute
- Bar chart: top pages by click count (grouped by `pageUrl`)
- Line chart: events timeline in 1-minute buckets

**To simulate a traffic spike:**
```bash
# Run multiple producers in parallel (from project root)
for i in {1..5}; do python producer/app.py --eps 20 & done
# Stop with: kill %1 %2 %3 %4 %5
```

---

## Architecture Recap

```
Python Producer (producer/app.py)
     │  JSON events: {userId, sessionId, eventType, pageUrl, ...}
     ▼
Kafka Topic: user-clickstream
(6 partitions, 7-day retention)
     │
     ▼
Pinot Realtime Ingestion
(Pinot Server consumes from Kafka continuously via pinot/table-config.json)
     │
     ▼
Pinot OLAP Table: clickstream_REALTIME
(Columnar storage, sub-second queries on millions of rows)
     │
     ▼
Apache Superset
(SQL queries via Pinot SQLAlchemy connector at pinot-broker:8099)
     │
     ▼
Browser Dashboard (auto-refresh every 30s)
```

---

## Teardown

```bash
docker compose down -v   # -v removes volumes (Kafka + Pinot data)
```
