import { fileURLToPath } from 'node:url';

import { config as loadEnv } from 'dotenv';
import { z } from 'zod';

// tests/helpers/env.ts -> repo root/.env
loadEnv({ path: fileURLToPath(new URL('../../.env', import.meta.url)), quiet: true });

const envSchema = z.object({
  SUPABASE_URL: z.string().url(),
  SUPABASE_PUBLISHABLE_KEY: z.string().min(1),
  SUPABASE_SERVICE_ROLE_KEY: z.string().min(1),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  const details = parsed.error.issues.map((issue) => `${issue.path.join('.')}: ${issue.message}`);
  throw new Error(
    [
      'Invalid/missing backend environment variables.',
      ...details,
      'Copy .env.example to .env and fill it with the hosted dev project URL, publishable key, and service-role key for test cleanup.',
    ].join('\n'),
  );
}

export const env = parsed.data;
