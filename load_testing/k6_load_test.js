import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter, Rate, Trend } from 'k6/metrics';

// Custom metrics for SRE Golden Signals
const IngestErrors = new Counter('ingest_errors');
const IngestSuccessRate = new Rate('ingest_success_rate');
const IngestLatency = new Trend('ingest_latency_ms');

export const options = {
  scenarios: {
    // 10x Traffic Spike Simulation Scenario
    traffic_spike: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '30s', target: 50 },   // Warm-up: 50 VUs (~100 req/s baseline)
        { duration: '1m',  target: 200 },  // Normal load: 200 VUs (~500 req/s)
        { duration: '30s', target: 1000 }, // 10x Traffic Burst: Rapid spike to 1000 VUs (~2,000 req/s)
        { duration: '2m',  target: 1000 }, // Sustained 10x peak load
        { duration: '30s', target: 50 },   // Cool-down: Return to baseline
        { duration: '30s', target: 0 },    // Ramp down
      ],
    },
  },
  thresholds: {
    // SRE SLA Thresholds
    'http_req_failed': ['rate<0.01'],             // Max 1% error rate during 10x spike
    'http_req_duration': ['p(95)<200', 'p(99)<500'], // 95% of requests < 200ms, 99% < 500ms
    'ingest_success_rate': ['rate>0.99'],         // 99% of buffered events accepted
  },
};

const BASE_URL = __ENV.TARGET_URL || 'http://localhost:8000';
const TENANTS = ['tenant-alpha', 'tenant-beta', 'tenant-gamma', 'tenant-enterprise'];
const EVENT_TYPES = ['page_view', 'signup', 'checkout_completed', 'feature_used', 'dashboard_export'];

function generateUUID() {
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
    const r = (Math.random() * 16) | 0;
    const v = c === 'x' ? r : (r & 0x3) | 0x8;
    return v.toString(16);
  });
}

export default function () {
  const tenant = TENANTS[Math.floor(Math.random() * TENANTS.length)];
  const eventType = EVENT_TYPES[Math.floor(Math.random() * EVENT_TYPES.length)];
  const isBatch = Math.random() < 0.25; // 25% of traffic is batch ingestion

  const headers = {
    'Content-Type': 'application/json',
    'X-Request-ID': generateUUID(),
  };

  if (isBatch) {
    // Batch Ingestion (10 events)
    const events = [];
    for (let i = 0; i < 10; i++) {
      events.push({
        event_id: generateUUID(),
        tenant_id: tenant,
        event_type: eventType,
        properties: {
          session_id: generateUUID(),
          browser: 'Chrome 125',
          duration_ms: Math.floor(Math.random() * 5000),
        },
      });
    }

    const payload = JSON.stringify({ events: events });
    const res = http.post(`${BASE_URL}/api/v1/events/batch`, payload, { headers: headers });

    const success = check(res, {
      'batch status is 202': (r) => r.status === 202,
      'batch queued 10': (r) => {
        try {
          return JSON.parse(r.body).events_queued === 10;
        } catch (e) {
          return false;
        }
      },
    });

    IngestSuccessRate.add(success);
    IngestLatency.add(res.timings.duration);
    if (!success) IngestErrors.add(1);
  } else {
    // Single Event Ingestion
    const payload = JSON.stringify({
      event_id: generateUUID(),
      tenant_id: tenant,
      event_type: eventType,
      properties: {
        url: '/pricing',
        utm_source: 'google',
        device: 'mobile',
      },
    });

    const res = http.post(`${BASE_URL}/api/v1/events`, payload, { headers: headers });

    const success = check(res, {
      'single status is 202': (r) => r.status === 202,
    });

    IngestSuccessRate.add(success);
    IngestLatency.add(res.timings.duration);
    if (!success) IngestErrors.add(1);
  }

  sleep(0.05); // Small delay between virtual user requests
}
