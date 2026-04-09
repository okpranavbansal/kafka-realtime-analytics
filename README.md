# Kafka Real-Time Analytics

![Runner-Up](https://img.shields.io/badge/Hackathon%202025-Runner--Up-silver)
![Apache Kafka](https://img.shields.io/badge/Apache%20Kafka-231F20?logo=apachekafka&logoColor=white)
![Apache Pinot](https://img.shields.io/badge/Apache%20Pinot-4285F4?logo=apache&logoColor=white)
![Apache Superset](https://img.shields.io/badge/Apache%20Superset-00A699?logo=apache&logoColor=white)

Real-time clickstream analytics pipeline built for the **2025 Hackathon** (Runner-Up). Tracks user interaction events, processes them through an Apache Kafka + Apache Pinot pipeline, and visualizes insights live in an Apache Superset dashboard.

---

## Architecture

```mermaid
flowchart LR
    subgraph producers [Event Producers]
        WebApp[Web Application\nUser Clicks]
        MobileApp[Mobile App\nUser Events]
        Simulator[Event Simulator\nProducer Script]
    end

    subgraph kafka [Apache Kafka]
        Topic[user-clickstream\ntopic\n12 partitions]
    end

    subgraph pinot [Apache Pinot]
        Controller[Pinot Controller]
        Broker[Pinot Broker]
        Server[Pinot Server\nRealtime Table]
        ZK[Zookeeper]
    end

    subgraph viz [Visualization]
        Superset[Apache Superset\nLive Dashboards]
    end

    producers -->|JSON events| Topic
    Topic -->|Realtime ingestion| Server
    Controller --> Server
    Broker --> Server
    ZK --> Controller
    Superset -->|SQL via JDBC| Broker
```

---

## Demo

A user clicks a button on the web app. Within **2 seconds**, the click appears in the Superset dashboard with:
- Page URL
- Event type (click, scroll, hover, purchase)
- User ID and session ID
- Geolocation (country, city)
- Device type

---

## Event Schema

```json
{
  "userId": "user-12345",
  "sessionId": "sess-abcde",
  "eventType": "click",
  "pageUrl": "/products/ai-copilot",
  "elementId": "buy-now-btn",
  "timestamp": 1717200000000,
  "country": "IN",
  "city": "Bangalore",
  "deviceType": "desktop",
  "referrer": "google.com"
}
```

---

## Stack

| Component | Role | Version |
|-----------|------|---------|
| Apache Kafka | Event streaming backbone | 3.7 |
| Apache Pinot | Real-time OLAP store | 1.1 |
| Apache Superset | BI dashboard | 3.1 |
| Python (confluent-kafka) | Event producer | 3.11 |
| Docker Compose | Local orchestration | — |

---

## Quick Start

```bash
# 1. Start the full stack
docker compose up -d

# Wait for services to be healthy (~60 seconds)
docker compose ps

# 2. Create Kafka topic + Pinot tables
./kafka/topics.sh
./pinot/create-tables.sh

# 3. Start the event simulator
cd producer
pip install -r requirements.txt
python app.py --eps 100

# 4. Open Superset dashboard
open http://localhost:8088
# Login: admin / admin
# Dashboard: "Clickstream Real-time Overview"
```

---

## Repository Structure

```
kafka-realtime-analytics/
├── README.md
├── docker-compose.yaml
├── producer/
│   ├── app.py               # Click event producer / simulator
│   ├── requirements.txt
│   └── Dockerfile
├── pinot/
│   ├── schema.json          # Pinot table schema
│   ├── table-config.json    # Realtime table config (Kafka consumer)
│   └── create-tables.sh     # Bootstrap script
├── kafka/
│   └── topics.sh            # Create Kafka topics
├── superset/
│   ├── superset-init.sh     # Bootstrap: datasource + dashboard import
│   └── dashboards/
│       └── clickstream-overview.json
├── docs/
│   ├── architecture.md      # Deep dive
│   └── demo-walkthrough.md  # Step-by-step demo
└── infrastructure/
    ├── confluent-cluster.tf # Confluent Cloud (production Kafka)
    └── confluent-topics.tf  # Production topic config
```

---

## Production Infrastructure

For production, we use **Confluent Cloud** (managed Kafka on AWS) instead of self-hosted Kafka. The same `producer/app.py` works with Confluent by updating `bootstrap.servers` and SSL config.

See [`infrastructure/`](infrastructure/) for the Terraform configs.

## Author

**Pranav Bansal** — AI Infrastructure & SRE Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=flat&logo=linkedin&logoColor=white)](https://linkedin.com/in/okpranavbansal)
[![GitHub](https://img.shields.io/badge/GitHub-181717?style=flat&logo=github&logoColor=white)](https://github.com/okpranavbansal)