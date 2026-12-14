import cors from 'cors';
import express, { type ErrorRequestHandler } from 'express';
import helmet from 'helmet';
import { corsOrigins } from './config.js';
import { healthRouter } from './routes/health.js';

export function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.use(helmet());
  // L'app mobile n'envoie pas d'en-tête Origin ; la liste ne concerne que la version web.
  app.use(cors({ origin: corsOrigins }));
  app.use(express.json({ limit: '100kb' }));

  app.use('/health', healthRouter);

  app.use((_req, res) => {
    res.status(404).json({ error: 'not_found' });
  });

  // Erreurs : journalisées côté serveur, jamais de détail SQL ni de chemin renvoyé au client (art. 10).
  const onError: ErrorRequestHandler = (err, _req, res, _next) => {
    console.error(err);
    res.status(500).json({ error: 'internal_error' });
  };
  app.use(onError);

  return app;
}
