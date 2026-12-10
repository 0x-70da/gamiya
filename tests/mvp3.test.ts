import { createHash, randomUUID } from 'node:crypto';

import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { afterEach, describe, expect, it } from 'vitest';

import { env } from './helpers/env.js';
import type { Database } from './types/database.js';

const options = { auth: { persistSession: false, autoRefreshToken: false } } as const;
const admin = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, options);
const userIds: string[] = [];
const gamiyaIds: string[] = [];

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

async function createUser(label: string) {
  const password = `Mvp3-${randomUUID()}!`;
  const email = `mvp3-${label}-${randomUUID()}@example.com`;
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
  return { client, id: created.user!.id };
}

async function createGamiya(
  client: SupabaseClient<Database>,
  payoutOrderMode: 'manual' | 'random',
) {
  const { data, error } = await client.rpc('create_gamiya', {
    p_name: 'MVP 3 schedule test',
    p_contribution_amount: 125_500,
    p_frequency: 'monthly',
    p_start_date: '2027-01-31',
    p_payout_order_mode: payoutOrderMode,
    p_max_members: 3,
  });
  expect(error).toBeNull();
  const id = requireValue(data, 'created gamiya id');
  gamiyaIds.push(id);
  return id;
}

async function joinByInvite(
  organizer: SupabaseClient<Database>,
  member: SupabaseClient<Database>,
  gamiyaId: string,
) {
  const { data: inviteCode, error: inviteError } = await organizer.rpc('create_invite', {
    p_gamiya_id: gamiyaId,
  });
  expect(inviteError).toBeNull();
  const { data: joinedId, error: joinError } = await member.rpc('join_gamiya', {
    p_code: requireValue(inviteCode, 'invite code'),
  });
  expect(joinError).toBeNull();
  expect(joinedId).toBe(gamiyaId);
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
    throw new Error('Failed to clean up test-owned MVP 3 gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('MVP 3 cleanup did not remove every test-owned gamiya.');
  }

  const deletedUserIds = [...userIds];
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 3 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('MVP 3 cleanup left an Auth user that it created.');
  }
});

describe('MVP 3 payout order and schedule', () => {
  it('rejects premature start, saves a manual order, and exposes the schedule only to members', async () => {
    const organizer = await createUser('organizer');
    const firstMember = await createUser('first-member');
    const secondMember = await createUser('second-member');
    const outsider = await createUser('outsider');
    const anon = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);
    const gamiyaId = await createGamiya(organizer.client, 'manual');

    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('MINIMUM_MEMBERS_REQUIRED');
    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: randomUUID() })).error?.message,
    ).toContain('GAMIYA_NOT_FOUND');
    expect(
      (await outsider.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_ORGANIZER');
    expect((await anon.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error?.code).toBe('42501');
    await joinByInvite(organizer.client, firstMember.client, gamiyaId);
    await joinByInvite(organizer.client, secondMember.client, gamiyaId);

    expect(
      (
        await firstMember.client.rpc('reorder_payout', {
          p_gamiya_id: gamiyaId,
          p_user_ids: [secondMember.id, organizer.id, firstMember.id],
        })
      ).error?.message,
    ).toContain('NOT_ORGANIZER');
    expect(
      (
        await organizer.client.rpc('reorder_payout', {
          p_gamiya_id: gamiyaId,
          p_user_ids: [organizer.id, organizer.id, secondMember.id],
        })
      ).error?.message,
    ).toContain('INVALID_PAYOUT_ORDER');

    const payoutOrder = [secondMember.id, organizer.id, firstMember.id];
    expect(
      (
        await organizer.client.rpc('reorder_payout', {
          p_gamiya_id: gamiyaId,
          p_user_ids: payoutOrder,
        })
      ).error,
    ).toBeNull();
    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error,
    ).toBeNull();

    const rounds = await organizer.client
      .from('rounds')
      .select('round_number, recipient_id, due_date, status')
      .eq('gamiya_id', gamiyaId)
      .order('round_number');
    expect(rounds.error).toBeNull();
    expect(rounds.data).toEqual([
      { round_number: 1, recipient_id: secondMember.id, due_date: '2027-01-31', status: 'active' },
      { round_number: 2, recipient_id: organizer.id, due_date: '2027-02-28', status: 'upcoming' },
      { round_number: 3, recipient_id: firstMember.id, due_date: '2027-03-31', status: 'upcoming' },
    ]);

    const contributions = await firstMember.client
      .from('contributions')
      .select('round_id, user_id, amount, status')
      .eq('gamiya_id', gamiyaId);
    expect(contributions.error).toBeNull();
    expect(contributions.data).toHaveLength(9);
    expect(
      contributions.data?.every((row) => row.amount === 125_500 && row.status === 'pending'),
    ).toBe(true);

    const outsiderRounds = await outsider.client
      .from('rounds')
      .select('id')
      .eq('gamiya_id', gamiyaId);
    expect(outsiderRounds.error).toBeNull();
    expect(outsiderRounds.data).toEqual([]);
    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('GAMIYA_NOT_DRAFT');
  });

  it('stores a reproducible random draw and gives every member exactly one round', async () => {
    const organizer = await createUser('random-organizer');
    const firstMember = await createUser('random-first-member');
    const secondMember = await createUser('random-second-member');
    const outsider = await createUser('random-outsider');
    const gamiyaId = await createGamiya(organizer.client, 'random');
    expect(
      (
        await organizer.client.rpc('reorder_payout', {
          p_gamiya_id: gamiyaId,
          p_user_ids: [],
        })
      ).error?.message,
    ).toContain('INVALID_PAYOUT_ORDER_MODE');
    await joinByInvite(organizer.client, firstMember.client, gamiyaId);
    await joinByInvite(organizer.client, secondMember.client, gamiyaId);
    expect(
      (await outsider.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_ORGANIZER');

    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error,
    ).toBeNull();
    const { data: draw, error: drawError } = await organizer.client
      .from('draw_records')
      .select('seed, algorithm, result_order')
      .eq('gamiya_id', gamiyaId)
      .single();
    expect(drawError).toBeNull();
    expect(draw?.algorithm).toBe('sha256-seed-utf8-uuid-v1');
    const seedHex = requireValue(draw?.seed, 'stored random seed').replace(/^\\x/, '');
    const expectedOrder = [organizer.id, firstMember.id, secondMember.id]
      .map((userId) => ({
        userId,
        digest: createHash('sha256')
          .update(Buffer.concat([Buffer.from(seedHex, 'hex'), Buffer.from(userId, 'utf8')]))
          .digest('hex'),
      }))
      .sort((left, right) =>
        left.digest === right.digest
          ? left.userId < right.userId
            ? -1
            : left.userId > right.userId
              ? 1
              : 0
          : left.digest < right.digest
            ? -1
            : 1,
      )
      .map(({ userId }) => userId);
    expect(draw?.result_order).toEqual(expectedOrder);

    const rounds = await firstMember.client
      .from('rounds')
      .select('round_number, recipient_id')
      .eq('gamiya_id', gamiyaId)
      .order('round_number');
    expect(rounds.data?.map(({ recipient_id }) => recipient_id)).toEqual(expectedOrder);
    expect(new Set(rounds.data?.map(({ recipient_id }) => recipient_id)).size).toBe(3);
    expect(
      (await firstMember.client.from('draw_records').select('id').eq('gamiya_id', gamiyaId)).error,
    ).toBeNull();
  });
});
