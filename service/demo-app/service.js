'use strict';

const http = require('http');
const os = require('os');

const APP_NAME = process.env.APP_NAME || 'unknown-app';
const VERSION = process.env.VERSION || '0.0.0';
const PORT = Number(process.env.PORT) || 8080;

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}

const server = http.createServer((req, res) => {
  const { method, url } = req;

  if (method === 'GET' && url === '/') {
    // APP_NAME/VERSION are read live from process.env on every request so
    // that env changes made by a test harness (e.g. before a re-check) are
    // reflected without needing a process restart.
    sendJson(res, 200, {
      app: process.env.APP_NAME || 'unknown-app',
      version: process.env.VERSION || '0.0.0',
      pod: os.hostname(),
    });
    return;
  }

  if (method === 'GET' && url === '/healthz') {
    sendJson(res, 200, { status: 'ok' });
    return;
  }

  sendJson(res, 404, { error: 'not found' });
});

server.listen(PORT, () => {
  console.log(`[${APP_NAME}@${VERSION}] listening on port ${PORT}`);
});

// Graceful shutdown so `docker stop` doesn't have to wait out the default
// SIGTERM grace period.
function shutdown(signal) {
  console.log(`received ${signal}, shutting down`);
  server.close(() => process.exit(0));
}
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
