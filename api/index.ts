import type { IncomingMessage, ServerResponse } from 'http';
import app from '../backend/src/server';

interface ServerlessResponse extends ServerResponse {
  status?: (code: number) => ServerlessResponse;
  json?: (body: unknown) => ServerlessResponse;
}

// Serverless function entrypoint for Vercel
export default function handler(req: IncomingMessage, res: ServerlessResponse) {
  try {
    return (app as (req: IncomingMessage, res: ServerlessResponse) => unknown)(req, res);
  } catch (error: unknown) {
    console.error('Unhandled serverless function crash:', error);
    if (!res.headersSent) {
      const payload = {
        error: 'Serverless invocation error',
        message: error instanceof Error ? error.message : 'Unknown internal error',
      };
      if (typeof res.status === 'function') {
        const statusRes = res.status(500);
        if (typeof statusRes?.json === 'function') {
          return statusRes.json(payload);
        }
      }
      res.statusCode = 500;
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify(payload));
    }
  }
}
