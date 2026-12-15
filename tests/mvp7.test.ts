import { randomUUID } from 'node:crypto';

import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { afterEach, describe, expect, it } from 'vitest';

import { env } from './helpers/env.js';
import type { Database } from './types/database.js';

const options = { auth: { persistSession: false, autoRefreshToken: false } } as const;
const admin = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, options);
const userIds: string[] = [];
const gamiyaIds: string[] = [];

type Client = SupabaseClient<Database>;
type Actor = { client: Client; id: string; email: string; password: string };

async function removeTestGamiyaChildren(gamiyaId: string) {
  for (const table of ['contributions', 'rounds', 'draw_records'] as const) {
    const { error } = await admin.from(table).delete().eq('gamiya_id', gamiyaId);
    if (error) throw new Error(`Failed to clean up test-owned ${table} rows.`, { cause: error });
  }
}

function requireValue<T>(value: T | null | undefined, label: string): T {
  if (value === null || value === undefined) throw new Error(`Expected ${label} to be present.`);
  return value;
}

async function createUser(label: string): Promise<Actor> {
  const password = `Mvp7-${randomUUID()}!`;
  const email = `mvp7-${label}-${randomUUID()}@example.com`;
  const { data: created, error: createError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { display_name: `${label} User` },
  });
  expect(createError).toBeNull();
  expect(created.user).not.toBeNull();
  userIds.push(created.user!.id);

  const client = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);
  const { error: signInError } = await client.auth.signInWithPassword({ email, password });
  expect(signInError).toBeNull();
  return { client, id: created.user!.id, email, password };
}

async function createStartedGamiya(organizer: Actor, members: Actor[]): Promise<string> {
  const { data, error } = await organizer.client.rpc('create_gamiya', {
    p_name: 'MVP 7 sweep test',
    p_contribution_amount: 125_500,
    p_frequency: 'monthly',
    p_start_date: '2027-01-15',
    p_payout_order_mode: 'manual',
    p_max_members: 3,
  });
  expect(error).toBeNull();
  const gamiyaId = requireValue(data, 'created gamiya id');
  gamiyaIds.push(gamiyaId);
  const { data: inviteCode, error: inviteError } = await organizer.client.rpc('create_invite', {
    p_gamiya_id: gamiyaId,
  });
  expect(inviteError).toBeNull();
  for (const member of members) {
    expect(
      (
        await member.client.rpc('join_gamiya', {
          p_code: requireValue(inviteCode, 'invite code'),
        })
      ).error,
    ).toBeNull();
  }
  expect(
    (
      await organizer.client.rpc('reorder_payout', {
        p_gamiya_id: gamiyaId,
        p_user_ids: [organizer.id, ...members.map((m) => m.id)],
      })
    ).error,
  ).toBeNull();
  expect((await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error).toBeNull();
  return gamiyaId;
}

afterEach(async () => {
  const expectedGamiyaCount = gamiyaIds.length;
  for (const id of gamiyaIds) await removeTestGamiyaChildren(id);
  const { data: removedGamiyas, error: gamiyaCleanupError } = await admin
    .from('gamiyas')
    .delete()
    .in('id', gamiyaIds)
    .select('id');
  gamiyaIds.length = 0;
  if (gamiyaCleanupError) {
    throw new Error('Failed to clean up test-owned MVP 7 gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('MVP 7 cleanup did not remove every test-owned gamiya.');
  }

  const deletedUserIds = [...userIds];
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 7 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('MVP 7 cleanup left an Auth user that it created.');
  }
});

describe('MVP 7 authorization sweep and account lifecycle', () => {
  it('enforces the role matrix across tables and RPCs', async () => {
    const organizer = await createUser('organizer');
    const member = await createUser('member');
    const memberTwo = await createUser('member-two');
    const outsider = await createUser('outsider');
    const anon = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);
    const gamiyaId = await createStartedGamiya(organizer, [member, memberTwo]);

    // ping is public by design.
    expect((await anon.rpc('ping')).data).toBe('pong');

    // Anon: no table reads, mutating RPCs denied.
    for (const table of ['gamiyas', 'contributions', 'notifications', 'device_tokens'] as const) {
      const { data, error } = await anon.from(table).select('id').limit(1);
      expect(error).not.toBeNull();
      expect(data).toBeNull();
    }
    expect(
      (await anon.rpc('claim_contribution', { p_contribution_id: randomUUID() })).error?.code,
    ).toBe('42501');
    expect((await anon.rpc('my_data_export')).error?.code).toBe('42501');
    expect((await anon.rpc('redispatch_notifications')).error?.code).toBe('42501');

    // Outsider: sees none of the gamiya's rows anywhere.
    const outsiderGamiyas = await outsider.client.from('gamiyas').select('id').eq('id', gamiyaId);
    expect(outsiderGamiyas.data).toHaveLength(0);
    const outsiderEvents = await outsider.client
      .from('activity_events')
      .select('id')
      .eq('gamiya_id', gamiyaId);
    expect(outsiderEvents.data).toHaveLength(0);
    expect(
      (await outsider.client.rpc('member_statement', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_MEMBER');

    // Member: reads the gamiya world, cannot use organizer-only paths.
    expect((await member.client.from('gamiyas').select('id').eq('id', gamiyaId)).data).toHaveLength(
      1,
    );
    expect(
      (await member.client.rpc('ledger_export', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_ORGANIZER');

    // Organizer: full read + export.
    const { data: ledger, error: ledgerError } = await organizer.client.rpc('ledger_export', {
      p_gamiya_id: gamiyaId,
    });
    expect(ledgerError).toBeNull();
    expect(ledger).toHaveLength(9);

    // Personal data export contains the caller's own rows only.
    const { data: exported, error: exportError } = await member.client.rpc('my_data_export');
    expect(exportError).toBeNull();
    const exportedRecord = exported as unknown as {
      profile: { id: string; display_name: string };
      memberships: { gamiya_id: string }[];
    };
    expect(exportedRecord.profile.id).toBe(member.id);
    expect(exportedRecord.memberships.map((m) => m.gamiya_id)).toContain(gamiyaId);
  });

  it('blocks delete-account for active organizers and anonymizes others', async () => {
    const organizer = await createUser('active-organizer');
    const member = await createUser('member');
    const memberTwo = await createUser('member-two');
    await createStartedGamiya(organizer, [member, memberTwo]);

    const blocked = await organizer.client.functions.invoke('delete-account');
    expect(blocked.error).not.toBeNull();
    expect(String((blocked.error as { message?: string })?.message ?? '')).toContain('non-2xx');
    const { data: stillNamed } = await admin
      .from('profiles')
      .select('display_name')
      .eq('id', organizer.id)
      .single();
    expect(stillNamed?.display_name).toBe('active-organizer User');

    const solo = await createUser('solo');
    const deletion = await solo.client.functions.invoke('delete-account');
    expect(deletion.error).toBeNull();
    const { data: anonymized } = await admin
      .from('profiles')
      .select('display_name, phone')
      .eq('id', solo.id)
      .single();
    expect(anonymized?.display_name).toBe('Deleted user');
    expect(anonymized?.phone).toBeNull();

    // Banned: a fresh sign-in with the same credentials now fails.
    const relogin = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);
    const { error: reloginError } = await relogin.auth.signInWithPassword({
      email: solo.email,
      password: solo.password,
    });
    expect(reloginError).not.toBeNull();
  });
});
