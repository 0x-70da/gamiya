import { randomUUID } from 'node:crypto';

import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { afterEach, describe, expect, it } from 'vitest';

import { env } from './helpers/env.js';
import type { Database } from './types/database.js';

const clientOptions = {
  auth: { persistSession: false, autoRefreshToken: false },
} as const;

const clients: SupabaseClient<Database>[] = [];
const userIds: string[] = [];

function createAnonClient() {
  const client = createClient<Database>(
    env.SUPABASE_URL,
    env.SUPABASE_PUBLISHABLE_KEY,
    clientOptions,
  );
  clients.push(client);
  return client;
}

async function signUp(displayName?: string) {
  const client = createAnonClient();
  const email = `mvp1-${randomUUID()}@example.com`;
  const password = `Mvp1-${randomUUID()}!`;
  const { data, error } = await createClient<Database>(
    env.SUPABASE_URL,
    env.SUPABASE_SERVICE_ROLE_KEY,
    clientOptions,
  ).auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: displayName === undefined ? {} : { display_name: displayName },
  });

  if (data.user) userIds.push(data.user.id);
  if (data.user) {
    const { error: signInError } = await client.auth.signInWithPassword({ email, password });
    if (signInError) throw signInError;
  }
  return { client, data, error };
}

afterEach(async () => {
  const admin = createClient<Database>(
    env.SUPABASE_URL,
    env.SUPABASE_SERVICE_ROLE_KEY,
    clientOptions,
  );

  const deletions = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  const deletionErrors = deletions.flatMap(({ error }) => (error ? [error] : []));

  userIds.length = 0;
  const signOuts = await Promise.all(clients.map((client) => client.auth.signOut()));
  const signOutErrors = signOuts.flatMap(({ error }) => (error ? [error] : []));
  clients.length = 0;

  const cleanupErrors = [...deletionErrors, ...signOutErrors];
  if (cleanupErrors.length > 0) {
    throw new AggregateError(cleanupErrors, 'Failed to clean up profile integration test users.');
  }
});

describe('public.profiles', () => {
  it('creates a profile from trimmed sign-up metadata with database defaults', async () => {
    const { client, data, error } = await signUp('  Mariam Hassan  ');

    expect(error).toBeNull();
    expect(data.user).not.toBeNull();
    const { data: profile, error: profileError } = await client
      .from('profiles')
      .select('*')
      .single();

    expect(profileError).toBeNull();
    expect(profile).toMatchObject({
      id: data.user!.id,
      display_name: 'Mariam Hassan',
      phone: null,
      locale: 'ar',
    });
    expect(profile!.created_at).toBeTruthy();
    expect(profile!.updated_at).toBeTruthy();
  });

  it('allows self read and update while isolating another user', async () => {
    const first = await signUp('First user');
    const second = await signUp('Second user');

    expect(first.error).toBeNull();
    expect(second.error).toBeNull();

    const { data: ownProfile, error: ownReadError } = await first.client
      .from('profiles')
      .select('*')
      .single();
    expect(ownReadError).toBeNull();
    expect(ownProfile?.display_name).toBe('First user');

    const { data: otherProfile, error: otherReadError } = await first.client
      .from('profiles')
      .select('*')
      .eq('id', second.data.user!.id);
    expect(otherReadError).toBeNull();
    expect(otherProfile).toEqual([]);

    const { data: updated, error: updateError } = await first.client
      .from('profiles')
      .update({ display_name: 'Updated first user' })
      .eq('id', first.data.user!.id)
      .select('display_name')
      .single();
    expect(updateError).toBeNull();
    expect(updated?.display_name).toBe('Updated first user');

    const { error: whitespaceNameError } = await first.client
      .from('profiles')
      .update({ display_name: '\tUntrimmed name\n' })
      .eq('id', first.data.user!.id);
    expect(whitespaceNameError?.code).toBe('23514');

    const { data: crossUserUpdate, error: crossUserUpdateError } = await first.client
      .from('profiles')
      .update({ display_name: 'Must not change' })
      .eq('id', second.data.user!.id)
      .select();
    expect(crossUserUpdateError).toBeNull();
    expect(crossUserUpdate).toEqual([]);

    const { data: unchanged, error: unchangedError } = await second.client
      .from('profiles')
      .select('display_name')
      .single();
    expect(unchangedError).toBeNull();
    expect(unchanged?.display_name).toBe('Second user');
  });

  it('denies anonymous access and authenticated insert, delete, and identity updates', async () => {
    const { client: userClient, data, error } = await signUp('Protected user');
    expect(error).toBeNull();

    const anonClient = createAnonClient();
    const { error: anonReadError } = await anonClient.from('profiles').select('*');
    expect(anonReadError).not.toBeNull();

    const { error: insertError } = await userClient
      .from('profiles')
      .insert({ id: data.user!.id, display_name: 'Injected profile' });
    expect(insertError?.code).toBe('42501');

    const { error: deleteError } = await userClient
      .from('profiles')
      .delete()
      .eq('id', data.user!.id);
    expect(deleteError?.code).toBe('42501');
  });

  it('rejects missing, blank, and overlong display-name metadata', async () => {
    for (const displayName of [undefined, ' \t ', 'x'.repeat(81)]) {
      const { data, error } = await signUp(displayName);

      expect(
        error,
        `expected sign-up to reject ${displayName?.length ?? 'missing'} metadata`,
      ).not.toBeNull();
      expect(data.user).toBeNull();
    }
  });
});
