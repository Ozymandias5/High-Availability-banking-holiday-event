const express = require('express');
const promClient = require('prom-client');

const app = express();
const PORT = 3000;

// Prometheus metrics
const register = new promClient.Registry();
promClient.collectDefaultMetrics({ register });

const httpRequestCounter = new promClient.Counter({
  name: 'http_requests_total',
  help: 'Total number of HTTP requests',
  labelNames: ['method', 'endpoint', 'status'],
  registers: [register]
});

const paymentCounter = new promClient.Counter({
  name: 'payments_processed_total',
  help: 'Total number of payments processed',
  labelNames: ['status'],
  registers: [register]
});

const fraudCounter = new promClient.Counter({
  name: 'fraud_attempts_total',
  help: 'Total number of fraud attempts blocked',
  registers: [register]
});

const paymentDuration = new promClient.Histogram({
  name: 'payment_duration_seconds',
  help: 'Payment processing duration',
  buckets: [0.1, 0.5, 1, 2, 5],
  registers: [register]
});

// Simple rate limiting (fraud detection)
const requestCounts = new Map();
const RATE_LIMIT = 50; // requests per minute
const WINDOW = 60000; // 1 minute

app.use(express.json());

// Middleware for metrics
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const duration = (Date.now() - start) / 1000;
    httpRequestCounter.inc({ method: req.method, endpoint: req.path, status: res.statusCode });
  });
  next();
});

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'healthy', timestamp: new Date().toISOString() });
});

// Fraud detection check
function checkFraud(ip) {
  const now = Date.now();
  if (!requestCounts.has(ip)) {
    requestCounts.set(ip, []);
  }
  
  const requests = requestCounts.get(ip);
  const recentRequests = requests.filter(time => now - time < WINDOW);
  
  if (recentRequests.length >= RATE_LIMIT) {
    return true; // Fraud detected
  }
  
  recentRequests.push(now);
  requestCounts.set(ip, recentRequests);
  return false;
}

// Payment endpoint
app.post('/api/payment', async (req, res) => {
  const end = paymentDuration.startTimer();
  const clientIp = req.ip;
  
  // Check for fraud
  if (checkFraud(clientIp)) {
    fraudCounter.inc();
    paymentCounter.inc({ status: 'blocked' });
    end();
    return res.status(429).json({ 
      status: 'blocked', 
      message: 'Too many requests - fraud detection triggered',
      timestamp: new Date().toISOString()
    });
  }
  
  // Simulate payment processing delay
  const processingTime = Math.random() * 200 + 100; // 100-300ms
  await new Promise(resolve => setTimeout(resolve, processingTime));
  
  // Random success/failure (95% success rate)
  const success = Math.random() > 0.05;
  
  if (success) {
    paymentCounter.inc({ status: 'success' });
    end();
    res.json({ 
      status: 'success', 
      transactionId: `TXN-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`,
      amount: req.body.amount || 100,
      timestamp: new Date().toISOString()
    });
  } else {
    paymentCounter.inc({ status: 'failed' });
    end();
    res.status(400).json({ 
      status: 'failed', 
      message: 'Payment processing failed',
      timestamp: new Date().toISOString()
    });
  }
});

// Metrics endpoint for Prometheus
app.get('/metrics', async (req, res) => {
  res.set('Content-Type', register.contentType);
  res.end(await register.metrics());
});

app.listen(PORT, () => {
  console.log(`Payment API running on port ${PORT}`);
  console.log(`Health check: http://localhost:${PORT}/health`);
  console.log(`Metrics: http://localhost:${PORT}/metrics`);
});
