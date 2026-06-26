import { createServer as createHttpServer } from 'node:http';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import { createAgentEngine } from './agent-engine.js';
import { VantageError } from './errors.js';
import { SeedRepository } from './seed-repository.js';

const DEFAULT_PORT = 8787;
const MAX_BODY_BYTES = 1024 * 1024;

export function createAgentServer({ repository, engine = createAgentEngine() }) {
  return createHttpServer(async (request, response) => {
    try {
      await routeRequest({ request, response, repository, engine });
    } catch (error) {
      sendError(response, error);
    }
  });
}

export async function startServer({
  port = Number(process.env.PORT ?? DEFAULT_PORT),
  assetsDir = process.env.VANTAGE_ASSETS_DIR ?? path.resolve(process.cwd(), '../assets'),
  engine = createAgentEngine(),
} = {}) {
  const repository = await SeedRepository.load({ assetsDir });
  const server = createAgentServer({ repository, engine });
  await new Promise((resolve) => server.listen(port, resolve));
  return { server, repository, port };
}

async function routeRequest({ request, response, repository, engine }) {
  const url = new URL(request.url, 'http://localhost');

  if (request.method === 'OPTIONS') {
    sendJson(response, 204, null);
    return;
  }

  if (request.method === 'GET' && url.pathname === '/health') {
    sendJson(response, 200, { ok: true, dataset: repository.summary() });
    return;
  }

  if (request.method === 'POST' && url.pathname === '/agent') {
    const body = await readJsonBody(request);
    const spec = await engine.buildSpec(body, repository);
    sendJson(response, 200, spec);
    return;
  }

  sendJson(response, 404, { error: { code: 'NOT_FOUND', message: `No route for ${request.method} ${url.pathname}.` } });
}

async function readJsonBody(request) {
  let bytes = 0;
  let body = '';
  for await (const chunk of request) {
    bytes += chunk.length;
    if (bytes > MAX_BODY_BYTES) {
      throw new VantageError('REQUEST_TOO_LARGE', 'Request body exceeds one megabyte.', { status: 413 });
    }
    body += chunk;
  }

  try {
    return body.length > 0 ? JSON.parse(body) : {};
  } catch (error) {
    throw new VantageError('BAD_JSON', 'Request body must be valid JSON.', {
      status: 400,
      details: { cause: error.message },
    });
  }
}

function sendJson(response, status, payload) {
  response.writeHead(status, {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET,POST,OPTIONS',
    'access-control-allow-headers': 'content-type',
    'content-type': 'application/json; charset=utf-8',
  });
  response.end(payload === null ? '' : `${JSON.stringify(payload)}\n`);
}

function sendError(response, error) {
  const status = Number.isInteger(error.status) ? error.status : 500;
  const payload = {
    error: {
      code: error.code ?? 'INTERNAL_ERROR',
      message: error.message ?? 'Unexpected backend error.',
    },
  };
  if (error.details !== undefined) {
    payload.error.details = error.details;
  }
  sendJson(response, status, payload);
}

const executedPath = process.argv[1] ? pathToFileURL(process.argv[1]).href : null;
if (import.meta.url === executedPath) {
  try {
    const { port, repository } = await startServer();
    console.log(`Vantage agent backend listening on http://localhost:${port}`);
    console.log(`Loaded seed dataset from ${repository.assetsDir}`);
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
