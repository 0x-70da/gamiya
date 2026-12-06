import { createClient } from '@supabase/supabase-js';
import { describe, expect, it } from 'vitest';

import { env } from './helpers/env.js';
import type { Database } from './types/database.js';

describe('public.ping()', () => {
  it('is callable by an anonymous client and returns pong', async () => {
    const client = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data, error } = await client.rpc('ping');

    expect(error).toBeNull();
    expect(data).toBe('pong');
  });
});
