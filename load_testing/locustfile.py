"""
Locust load testing scenario for Chirpify Analytics Platform.
Run with: locust -f load_testing/locustfile.py --host http://localhost:8000
"""

import uuid
import random
from locust import HttpUser, task, between

TENANTS = ["tenant-enterprise", "tenant-fintech", "tenant-ecommerce", "tenant-saas"]
EVENT_TYPES = ["user_signup", "checkout_completed", "page_view", "invoice_generated"]


class ChirpifyAnalyticsUser(HttpUser):
    wait_time = between(0.01, 0.1)

    @task(4)
    def ingest_single_event(self):
        """Simulate single real-time event ingestion (80% of traffic)."""
        payload = {
            "event_id": str(uuid.uuid4()),
            "tenant_id": random.choice(TENANTS),
            "event_type": random.choice(EVENT_TYPES),
            "properties": {
                "page": "/dashboard",
                "browser": "Safari",
                "screen_width": 1920
            }
        }
        self.client.post(
            "/api/v1/events",
            json=payload,
            headers={"X-Request-ID": str(uuid.uuid4())}
        )

    @task(1)
    def ingest_event_batch(self):
        """Simulate bulk batch event ingestion (20% of traffic)."""
        events = [
            {
                "event_id": str(uuid.uuid4()),
                "tenant_id": random.choice(TENANTS),
                "event_type": random.choice(EVENT_TYPES),
                "properties": {
                    "batch_index": i,
                    "session_id": str(uuid.uuid4())
                }
            }
            for i in range(10)
        ]
        self.client.post(
            "/api/v1/events/batch",
            json={"events": events},
            headers={"X-Request-ID": str(uuid.uuid4())}
        )
