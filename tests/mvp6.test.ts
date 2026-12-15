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
type Actor = { client: Client; id: string };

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
  const password = `Mvp6-${randomUUID()}!`;
  const email = `mvp6-${label}-${randomUUID()}@example.com`;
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
    throw new Error('Failed to clean up test-owned MVP 6 gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('MVP 6 cleanup did not remove every test-owned gamiya.');
  }

  const deletedUserIds = [...userIds];
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 6 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('MVP 6 cleanup left an Auth user that it created.');
  }
});

describe('MVP 6 transparency', () => {
  it('paginates the feed stably and keeps statement/ledger totals consistent', async () => {
    const organizer = await createUser('organizer');
    const memberOne = await createUser('member-one');
    const memberTwo = await createUser('member-two');
    const outsider = await createUser('outsider');
    const anon = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);

    const { data: gamiyaData, error: createError } = await organizer.client.rpc('create_gamiya', {
      p_name: 'MVP 6 transparency test',
      p_contribution_amount: 125_500,
      p_frequency: 'monthly',
      p_start_date: '2027-01-15',
      p_payout_order_mode: 'manual',
      p_max_members: 3,
    });
    expect(createError).toBeNull();
    const gamiyaId = requireValue(gamiyaData, 'created gamiya id');
    gamiyaIds.push(gamiyaId);

    const { data: inviteCode, error: inviteError } = await organizer.client.rpc('create_invite', {
      p_gamiya_id: gamiyaId,
    });
    expect(inviteError).toBeNull();
    for (const member of [memberOne, memberTwo]) {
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
          p_user_ids: [memberOne.id, organizer.id, memberTwo.id],
        })
      ).error,
    ).toBeNull();
    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error,
    ).toBeNull();

    // One confirmed and one claimed contribution in round 1.
    const { data: roundOne } = await organizer.client
      .from('rounds')
      .select('id')
      .eq('gamiya_id', gamiyaId)
      .eq('round_number', 1)
      .single();
    const roundOneId = requireValue(roundOne, 'round 1').id;
    const contributionOf = async (userId: string) => {
      const { data, error } = await organizer.client
        .from('contributions')
        .select('id')
        .eq('round_id', roundOneId)
        .eq('user_id', userId)
        .single();
      expect(error).toBeNull();
      return requireValue(data, 'contribution id').id;
    };
    const memberOneContribution = await contributionOf(memberOne.id);
    const memberTwoContribution = await contributionOf(memberTwo.id);
    expect(
      (
        await memberOne.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error,
    ).toBeNull();
    expect(
      (
        await organizer.client.rpc('confirm_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error,
    ).toBeNull();
    expect(
      (
        await memberTwo.client.rpc('claim_contribution', {
          p_contribution_id: memberTwoContribution,
        })
      ).error,
    ).toBeNull();

    // --- Activity feed: permissions, then a full keyset walk.
    expect(
      (await outsider.client.rpc('activity_feed', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_MEMBER');
    expect((await anon.rpc('activity_feed', { p_gamiya_id: gamiyaId })).error?.code).toBe('42501');
    expect(
      (await memberOne.client.rpc('activity_feed', { p_gamiya_id: randomUUID() })).error?.message,
    ).toContain('NOT_MEMBER');
    expect(
      (
        await memberOne.client.rpc('activity_feed', {
          p_gamiya_id: gamiyaId,
          p_limit: 0,
        })
      ).error?.message,
    ).toContain('INVALID_LIMIT');

    const { count: totalEvents } = await organizer.client
      .from('activity_events')
      .select('id', { count: 'exact', head: true })
      .eq('gamiya_id', gamiyaId);

    const seen: string[] = [];
    const seenCreatedAt: string[] = [];
    let cursor: { created_at: string; id: string } | null = null;
    for (;;) {
      const { data: page, error } = await memberOne.client.rpc('activity_feed', {
        p_gamiya_id: gamiyaId,
        p_before_created_at: cursor?.created_at,
        p_before_id: cursor?.id,
        p_limit: 2,
      });
      expect(error).toBeNull();
      const rows: { id: string; created_at: string }[] = page ?? [];
      if (rows.length === 0) break;
      for (const row of rows) {
        seen.push(row.id);
        seenCreatedAt.push(row.created_at);
      }
      const last = rows[rows.length - 1];
      cursor = { created_at: last?.created_at ?? '', id: last?.id ?? '' };
      if (rows.length < 2) break;
    }
    expect(seen.length).toBe(totalEvents);
    expect(new Set(seen).size).toBe(seen.length);
    const sortedDesc = [...seenCreatedAt].sort().reverse();
    expect(seenCreatedAt).toEqual(sortedDesc);

    // --- Member statement totals agree with the ledger rows.
    expect(
      (await outsider.client.rpc('member_statement', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_MEMBER');
    const { data: statement, error: statementError } = await memberOne.client.rpc(
      'member_statement',
      { p_gamiya_id: gamiyaId },
    );
    expect(statementError).toBeNull();
    expect(statement).toHaveLength(3);
    const mine = statement?.find((row) => row.user_id === memberOne.id);
    expect(mine?.paid_count).toBe(1);
    expect(mine?.paid_amount).toBe(125_500);
    expect(mine?.pending_count).toBe(2);
    expect(mine?.pending_amount).toBe(251_000);
    expect(mine?.to_receive_count).toBe(1);
    expect(mine?.to_receive_amount).toBe(125_500);
    expect(mine?.next_receive_due).toBe('2027-01-15');

    // --- Ledger export is organizer-only and complete.
    expect((await anon.rpc('member_statement', { p_gamiya_id: gamiyaId })).error?.code).toBe(
      '42501',
    );
    expect(
      (await memberOne.client.rpc('ledger_export', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('NOT_ORGANIZER');
    // Outsiders cannot even see the gamiya under RLS, so the export lookup
    // reports GAMYA_NOT_FOUND (same for random ids — no existence oracle).
    expect(
      (await outsider.client.rpc('ledger_export', { p_gamiya_id: gamiyaId })).error?.message,
    ).toContain('GAMIYA_NOT_FOUND');
    expect((await anon.rpc('ledger_export', { p_gamiya_id: gamiyaId })).error?.code).toBe('42501');
    const { data: ledger, error: ledgerError } = await organizer.client.rpc('ledger_export', {
      p_gamiya_id: gamiyaId,
    });
    expect(ledgerError).toBeNull();
    expect(ledger).toHaveLength(9);
    const confirmedTotal = (ledger ?? [])
      .filter((row) => row.status === 'confirmed')
      .reduce((sum, row) => sum + row.amount, 0);
    const statementPaidTotal = (statement ?? []).reduce((sum, row) => sum + row.paid_amount, 0);
    expect(confirmedTotal).toBe(statementPaidTotal);
    expect(confirmedTotal).toBe(125_500);
    const firstRow = ledger?.find((row) => row.round_number === 1 && row.payer_id === memberOne.id);
    expect(firstRow?.recipient_id).toBe(memberOne.id);
    expect(firstRow?.status).toBe('confirmed');
  });
});
