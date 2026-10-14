from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
from fastapi import Response

# ------------------------------------------------------------------------------
# Prometheus Metrics: SRE Golden Signals (Traffic, Latency, Errors, Saturation)
# ------------------------------------------------------------------------------

# 1. Traffic & Errors: Total HTTP Requests
HTTP_REQUESTS_TOTAL = Counter(
    "chirpify_http_requests_total",
    "Total HTTP request count partitioned by method, endpoint, and status",
    ["method", "endpoint", "status_code"],
)

# 2. Latency: High-resolution histogram with buckets tailored for SaaS APIs
HTTP_REQUEST_DURATION_SECONDS = Histogram(
    "chirpify_http_request_duration_seconds",
    "HTTP request latency in seconds",
    ["endpoint"],
    buckets=[0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0],
)

# 3. Business Telemetry: Events Ingested
EVENTS_INGESTED_TOTAL = Counter(
    "chirpify_events_ingested_total",
    "Total events buffered into SQS queue",
    ["tenant_id", "event_type"],
)

# 4. Saturation: Active concurrent requests currently being processed
ACTIVE_REQUESTS = Gauge(
    "chirpify_active_requests",
    "Number of currently active in-flight requests",
)


def metrics_endpoint() -> Response:
    """Returns Prometheus exposition formatted metrics for scraping."""
    return Response(
        content=generate_latest(),
        media_type=CONTENT_TYPE_LATEST,
    )
