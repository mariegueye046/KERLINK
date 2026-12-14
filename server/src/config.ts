import 'dotenv/config';
import { z } from 'zod';

// Configuration validée au démarrage : le serveur refuse de démarrer si une variable manque.
const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(4000),
  DATABASE_URL: z.string().min(1, 'DATABASE_URL manquante'),
  JWT_SECRET: z.string().min(32, 'JWT_SECRET doit faire au moins 32 caractères'),
  CORS_ORIGINS: z.string().default(''),
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  console.error('Configuration invalide :', parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join(' ; '));
  process.exit(1);
}

export const config = parsed.data;
export const corsOrigins = config.CORS_ORIGINS.split(',').map((o) => o.trim()).filter(Boolean);
