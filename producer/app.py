#!/usr/bin/env python3
"""
Click event producer — simulates user clickstream events
Publishes JSON events to Kafka topic: user-clickstream

Usage:
  python app.py                              # default: 10 events/sec, 60 seconds
  python app.py --eps 100 --duration 300     # 100 events/sec for 5 minutes
  python app.py --confluent                  # use Confluent Cloud (set env vars)
"""

import json
import os
import random
import time
import argparse
import uuid
from datetime import datetime, timezone
from confluent_kafka import Producer

# --- Config ---
KAFKA_BOOTSTRAP = os.getenv("KAFKA_BOOTSTRAP_SERVERS", "localhost:9092")
TOPIC = os.getenv("TOPIC_NAME", "user-clickstream")
CONFLUENT_API_KEY = os.getenv("CONFLUENT_API_KEY", "")
CONFLUENT_API_SECRET = os.getenv("CONFLUENT_API_SECRET", "")

# --- Sample data pools ---
PAGES = [
    "/", "/products/ai-copilot", "/pricing", "/demo", "/blog/ai-sales",
    "/features/account-intelligence", "/features/outreach", "/about", "/contact",
]
EVENT_TYPES = ["page_view", "click", "scroll", "form_submit", "video_play", "purchase"]
ELEMENTS = ["cta-button", "nav-link", "pricing-card", "demo-btn", "signup-form", "feature-card"]
COUNTRIES = ["IN", "US", "GB", "DE", "AU", "SG", "AE", "CA"]
CITIES = {
    "IN": ["Bangalore", "Mumbai", "Delhi", "Hyderabad"],
    "US": ["San Francisco", "New York", "Austin", "Seattle"],
    "GB": ["London", "Manchester"],
    "DE": ["Berlin", "Munich"],
    "AU": ["Sydney", "Melbourne"],
    "SG": ["Singapore"],
    "AE": ["Dubai"],
    "CA": ["Toronto", "Vancouver"],
}
DEVICES = ["desktop", "mobile", "tablet"]
REFERRERS = ["google.com", "linkedin.com", "direct", "twitter.com", "email", "github.com"]

# Simulate ~50 concurrent users
USER_POOL = [f"user-{i:05d}" for i in range(1, 51)]
SESSION_POOL = {u: str(uuid.uuid4())[:8] for u in USER_POOL}


def make_event(user_id: str) -> dict:
    country = random.choice(COUNTRIES)
    return {
        "userId": user_id,
        "sessionId": SESSION_POOL[user_id],
        "eventType": random.choices(
            EVENT_TYPES, weights=[30, 40, 15, 5, 5, 5]
        )[0],
        "pageUrl": random.choice(PAGES),
        "elementId": random.choice(ELEMENTS),
        "timestamp": int(datetime.now(timezone.utc).timestamp() * 1000),
        "country": country,
        "city": random.choice(CITIES[country]),
        "deviceType": random.choice(DEVICES),
        "referrer": random.choice(REFERRERS),
    }


def delivery_report(err, msg):
    if err:
        print(f"[ERROR] Delivery failed: {err}")


def get_producer_config(use_confluent: bool) -> dict:
    if use_confluent:
        return {
            "bootstrap.servers": KAFKA_BOOTSTRAP,
            "security.protocol": "SASL_SSL",
            "sasl.mechanisms": "PLAIN",
            "sasl.username": CONFLUENT_API_KEY,
            "sasl.password": CONFLUENT_API_SECRET,
        }
    return {"bootstrap.servers": KAFKA_BOOTSTRAP}


def main():
    parser = argparse.ArgumentParser(description="Clickstream event producer")
    parser.add_argument("--eps", type=float, default=10, help="Events per second")
    parser.add_argument("--duration", type=int, default=60, help="Duration in seconds (0=forever)")
    parser.add_argument("--confluent", action="store_true", help="Use Confluent Cloud config")
    args = parser.parse_args()

    config = get_producer_config(args.confluent)
    producer = Producer(config)

    print(f"Producing to {TOPIC} at {KAFKA_BOOTSTRAP}")
    print(f"Rate: {args.eps} events/sec | Duration: {args.duration}s (0=forever)")
    print("Press Ctrl+C to stop\n")

    interval = 1.0 / args.eps
    count = 0
    start = time.time()

    try:
        while True:
            if args.duration > 0 and (time.time() - start) >= args.duration:
                break

            user = random.choice(USER_POOL)
            event = make_event(user)
            payload = json.dumps(event).encode("utf-8")

            producer.produce(
                TOPIC,
                key=event["userId"].encode("utf-8"),
                value=payload,
                callback=delivery_report,
            )
            producer.poll(0)

            count += 1
            if count % 100 == 0:
                elapsed = time.time() - start
                print(f"  {count} events | {count/elapsed:.1f} eps | {elapsed:.1f}s elapsed")

            time.sleep(interval)

    except KeyboardInterrupt:
        print("\nStopping...")
    finally:
        producer.flush(30)
        elapsed = time.time() - start
        print(f"\nDone. {count} events in {elapsed:.1f}s ({count/elapsed:.1f} eps avg)")


if __name__ == "__main__":
    main()
