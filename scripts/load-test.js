import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');

// Test configuration
export const options = {
  stages: [
    { duration: '30s', target: 10 },   // Warm up - 10 users
    { duration: '1m', target: 100 },   // Spike - ramp to 100 users
    { duration: '2m', target: 100 },   // Sustain high load
    { duration: '30s', target: 10 },   // Scale down
    { duration: '30s', target: 0 },    // Cool down
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'], // 95% of requests should be below 500ms
    errors: ['rate<0.1'],             // Error rate should be less than 10%
  },
};

// Load balancer URL will be passed as environment variable
const BASE_URL = __ENV.API_URL || 'http://localhost';

export default function () {
  // Generate random payment data
  const payload = JSON.stringify({
    amount: Math.floor(Math.random() * 1000) + 10,
    currency: 'USD',
    customerId: `customer-${Math.floor(Math.random() * 10000)}`,
    timestamp: new Date().toISOString(),
  });

  const params = {
    headers: {
      'Content-Type': 'application/json',
    },
  };

  // Send payment request
  const response = http.post(`${BASE_URL}/api/payment`, payload, params);

  // Check response
  const result = check(response, {
    'status is 200': (r) => r.status === 200,
    'response has status': (r) => r.json('status') !== undefined,
    'response time < 500ms': (r) => r.timings.duration < 500,
  });

  errorRate.add(!result);

  // Random sleep between 0.5 and 1.5 seconds
  sleep(Math.random() + 0.5);
}

export function handleSummary(data) {
  return {
    'stdout': textSummary(data, { indent: ' ', enableColors: true }),
  };
}

function textSummary(data, options) {
  const indent = options.indent || '';
  const colors = options.enableColors;
  
  let summary = '\n' + indent + '========== Load Test Summary ==========\n';
  summary += indent + `Total Requests: ${data.metrics.http_reqs.values.count}\n`;
  summary += indent + `Request Rate: ${data.metrics.http_reqs.values.rate.toFixed(2)}/s\n`;
  summary += indent + `Average Duration: ${data.metrics.http_req_duration.values.avg.toFixed(2)}ms\n`;
  summary += indent + `95th Percentile: ${data.metrics.http_req_duration.values['p(95)'].toFixed(2)}ms\n`;
  summary += indent + `Error Rate: ${(data.metrics.errors.values.rate * 100).toFixed(2)}%\n`;
  summary += indent + '=======================================\n';
  
  return summary;
}
