# Architecture Deep Dive

## Data Flow

```mermaid
sequenceDiagram
    participant User as User Browser
    participant App as Web App
    participant Kafka as Kafka (user-clickstream)
    participant Pinot as Apache Pinot
    participant Superset as Superset Dashboard

    User->>App: Clicks a button
    App->>Kafka: Produce JSON event (userId, eventType, pageUrl, timestamp, ...)
    Note over Kafka: Partition by userId key<br/>12 partitions for parallelism
    Kafka->>Pinot: Realtime segment ingestion<br/>(one consumer per partition)
    Note over Pinot: Indexes inverted on eventType, country,<br/>deviceType, pageUrl
    Superset->>Pinot: SQL query via JDBC<br/>SELECT eventType, COUNT(*) FROM clickstream...
    Pinot->>Superset: Query result < 100ms
    Superset->>User: Live chart updates every 5 seconds
```

---

## Why Apache Pinot?

We evaluated three options for the real-time OLAP layer:

| | Apache Pinot | Apache Druid | ClickHouse |
|--|-------------|-------------|-----------|
| Kafka native ingestion | Native (realtime table) | Native (Kafka indexing service) | Via Kafka table engine |
| Query latency (P99) | < 100ms | < 100ms | < 500ms |
| Sub-second data freshness | Yes (Pinot realtime) | Yes | With polling (not native) |
| Operational complexity | Medium | High | Low |
| Hackathon setup speed | Fast | Slow | Fast |

**We chose Pinot** because of its native Kafka integration with virtually no lag — events appear in query results within 1-2 seconds of production.

---

## Pinot Realtime Segment Architecture

```
Kafka Partition 0 → Pinot Server (consuming segment 0)
Kafka Partition 1 → Pinot Server (consuming segment 1)
...
Kafka Partition 11 → Pinot Server (consuming segment 11)

When segment reaches 50,000 rows OR 1 hour:
  → Flush to completed segment
  → Available for all brokers
  → New consuming segment starts
```

---

## Superset Queries Used in Dashboard

```sql
-- Events per minute (time series chart)
SELECT
  DATETIMECONVERT(timestamp, '1:MILLISECONDS:EPOCH', '1:MILLISECONDS:EPOCH', '1:MINUTES') as minute,
  COUNT(*) as event_count
FROM clickstream
WHERE timestamp > ago('PT1H')
GROUP BY minute
ORDER BY minute

-- Top pages by unique users
SELECT
  pageUrl,
  COUNT(DISTINCT userId) as unique_users,
  COUNT(*) as total_events
FROM clickstream
WHERE timestamp > ago('PT24H')
GROUP BY pageUrl
ORDER BY unique_users DESC
LIMIT 10

-- Events by country (for map visualization)
SELECT country, COUNT(*) as events
FROM clickstream
WHERE timestamp > ago('PT1H')
GROUP BY country

-- Conversion funnel
SELECT
  eventType,
  COUNT(DISTINCT sessionId) as sessions
FROM clickstream
WHERE timestamp > ago('PT24H')
  AND eventType IN ('page_view', 'click', 'form_submit', 'purchase')
GROUP BY eventType
ORDER BY sessions DESC
```

---

## Hackathon Learnings

1. **Pinot controller startup order matters** — Pinot controller must be fully healthy before creating tables. The `create-tables.sh` script has a health check loop.

2. **Partition key selection** — Using `userId` as the Kafka key ensures all events from one user go to the same partition. This is important for session-level analysis (ordering preserved per user).

3. **Superset auto-refresh** — Superset dashboards can refresh every 5 seconds, but with 12 Pinot partitions and ~100ms query latency, this felt truly real-time in the demo.

4. **Demo effect** — We used the event simulator at 200 eps during the demo to make the charts visually dramatic. Real production traffic is lower but the architecture scales linearly.
