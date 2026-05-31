'use strict';

const http = require('http');
const os = require('os');
const crypto = require('crypto');

const PORT = process.env.PORT || 3000;
const APP_VERSION = process.env.APP_VERSION || '1.0.0';
const startTime = Date.now();

const routes = {
  'GET /health': handleHealth,
  'GET /': handleRoot,
  'GET /api/users': handleUsers,
  'POST /api/echo': handleEcho,
  'GET /metrics': handleMetrics,
};

let requestCount = 0;
let errorCount = 0;

function handleHealth(req, res) {
  const uptime = Math.floor((Date.now() - startTime) / 1000);
  respond(res, 200, {
    status: 'healthy',
    version: APP_VERSION,
    uptime_seconds: uptime,
    hostname: os.hostname(),
  });
}

function handleRoot(req, res) {
  respond(res, 200, {
    message: 'DevSecOps sample app',
    version: APP_VERSION,
    endpoints: ['/health', '/api/users', '/api/echo', '/metrics'],
  });
}

function handleUsers(req, res) {
  const users = [
    { id: crypto.randomUUID(), name: 'Alice', role: 'admin' },
    { id: crypto.randomUUID(), name: 'Bob', role: 'user' },
    { id: crypto.randomUUID(), name: 'Carol', role: 'user' },
  ];
  respond(res, 200, { users, total: users.length });
}

function handleEcho(req, res) {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const data = body ? JSON.parse(body) : {};
      respond(res, 200, { echo: data, timestamp: new Date().toISOString() });
    } catch (e) {
      respond(res, 400, { error: 'Invalid JSON' });
    }
  });
}

function handleMetrics(req, res) {
  const uptime = Math.floor((Date.now() - startTime) / 1000);
  const metrics = [
    `# HELP app_requests_total Total HTTP requests`,
    `# TYPE app_requests_total counter`,
    `app_requests_total ${requestCount}`,
    `# HELP app_errors_total Total HTTP errors`,
    `# TYPE app_errors_total counter`,
    `app_errors_total ${errorCount}`,
    `# HELP app_uptime_seconds Application uptime`,
    `# TYPE app_uptime_seconds gauge`,
    `app_uptime_seconds ${uptime}`,
  ].join('\n');
  res.writeHead(200, { 'Content-Type': 'text/plain; version=0.0.4' });
  res.end(metrics + '\n');
}

function respond(res, statusCode, data) {
  const body = JSON.stringify(data);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json',
    'Content-Length': Buffer.byteLength(body),
    'X-Content-Type-Options': 'nosniff',
  });
  res.end(body);
}

const server = http.createServer((req, res) => {
  requestCount++;
  const key = `${req.method} ${req.url.split('?')[0]}`;
  const handler = routes[key];

  if (handler) {
    try {
      handler(req, res);
    } catch (err) {
      errorCount++;
      console.error(`Error handling ${key}:`, err.message);
      respond(res, 500, { error: 'Internal server error' });
    }
  } else {
    errorCount++;
    respond(res, 404, { error: 'Not found', path: req.url });
  }
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`DevSecOps sample app listening on port ${PORT}`);
  console.log(`Version: ${APP_VERSION}`);
});

process.on('SIGTERM', () => {
  console.log('SIGTERM received, shutting down gracefully...');
  server.close(() => process.exit(0));
});

process.on('SIGINT', () => {
  server.close(() => process.exit(0));
});
