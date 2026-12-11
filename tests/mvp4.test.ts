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
  const password = `Mvp4-${randomUUID()}!`;
  const email = `mvp4-${label}-${randomUUID()}@example.com`;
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

async function createAndStart(
  organizer: Actor,
  members: Actor[],
  order: string[],
): Promise<{ gamiyaId: string; rounds: { id: string; round_number: number }[] }> {
  const { data, error } = await organizer.client.rpc('create_gamiya', {
    p_name: 'MVP 4 contributions test',
    p_contribution_amount: 125_500,
    // Round 1 falls due in the past so overdue derivation is observable.
    p_frequency: 'monthly',
    p_start_date: '2026-12-01',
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
    const { error: joinError } = await member.client.rpc('join_gamiya', {
      p_code: requireValue(inviteCode, 'invite code'),
    });
    expect(joinError).toBeNull();
  }

  const { error: reorderError } = await organizer.client.rpc('reorder_payout', {
    p_gamiya_id: gamiyaId,
    p_user_ids: order,
  });
  expect(reorderError).toBeNull();
  const { error: startError } = await organizer.client.rpc('start_gamiya', {
    p_gamiya_id: gamiyaId,
  });
  expect(startError).toBeNull();

  const { data: rounds, error: roundsError } = await organizer.client
    .from('rounds')
    .select('id, round_number')
    .eq('gamiya_id', gamiyaId)
    .order('round_number');
  expect(roundsError).toBeNull();
  return { gamiyaId, rounds: requireValue(rounds, 'rounds') };
}

async function contributionIdFor(reader: Client, roundId: string, userId: string): Promise<string> {
  const { data, error } = await reader
    .from('contributions')
    .select('id')
    .eq('round_id', roundId)
    .eq('user_id', userId)
    .single();
  expect(error).toBeNull();
  return requireValue(data, 'contribution id').id;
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
    throw new Error('Failed to clean up test-owned MVP 4 gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('MVP 4 cleanup did not remove every test-owned gamiya.');
  }

  const deletedUserIds = [...userIds];
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 4 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('MVP 4 cleanup left an Auth user that it created.');
  }
});

describe('MVP 4 contribution tracking', () => {
  it('claims, rejects, re-claims, confirms and advances every round exactly once', async () => {
    const organizer = await createUser('organizer');
    const memberOne = await createUser('member-one');
    const memberTwo = await createUser('member-two');
    const outsider = await createUser('outsider');
    const anon = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);
    const actors = [organizer, memberOne, memberTwo];
    const byId = new Map(actors.map((actor) => [actor.id, actor]));

    // Round 1 recipient is memberOne, round 2 is the organizer, round 3 memberTwo.
    const { gamiyaId, rounds } = await createAndStart(
      organizer,
      [memberOne, memberTwo],
      [memberOne.id, organizer.id, memberTwo.id],
    );
    const roundOneId = requireValue(rounds[0], 'round 1').id;

    // Authorization and state guards before anyone claims.
    const memberOneContribution = await contributionIdFor(
      organizer.client,
      roundOneId,
      memberOne.id,
    );
    expect(
      (
        await outsider.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error?.message,
    ).toContain('NOT_CONTRIBUTION_OWNER');
    expect(
      (
        await memberTwo.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error?.message,
    ).toContain('NOT_CONTRIBUTION_OWNER');
    expect(
      (await memberOne.client.rpc('claim_contribution', { p_contribution_id: randomUUID() })).error
        ?.message,
    ).toContain('CONTRIBUTION_NOT_FOUND');
    expect(
      (await anon.rpc('claim_contribution', { p_contribution_id: memberOneContribution })).error
        ?.code,
    ).toBe('42501');
    expect(
      (
        await organizer.client.rpc('confirm_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_CLAIMED');
    expect(
      (await organizer.client.rpc('confirm_contribution', { p_contribution_id: randomUUID() }))
        .error?.message,
    ).toContain('CONTRIBUTION_NOT_FOUND');
    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: randomUUID(),
          p_reason: 'no such contribution',
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_FOUND');
    expect(
      (await anon.rpc('confirm_contribution', { p_contribution_id: memberOneContribution })).error
        ?.code,
    ).toBe('42501');
    expect(
      (
        await anon.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: 'anon reject',
        })
      ).error?.code,
    ).toBe('42501');
    expect((await anon.rpc('my_dues')).error?.code).toBe('42501');

    // my_dues: three outstanding rounds, the first already overdue (Cairo date).
    const { data: dues, error: duesError } = await memberOne.client.rpc('my_dues');
    expect(duesError).toBeNull();
    expect(dues).toHaveLength(3);
    expect(requireValue(dues?.[0], 'first due').overdue).toBe(true);
    expect(requireValue(dues?.[0], 'first due').round_number).toBe(1);

    // The status view is invisible to outsiders.
    const { data: outsiderView, error: viewError } = await outsider.client
      .from('contribution_status')
      .select('contribution_id')
      .eq('gamiya_id', gamiyaId);
    expect(viewError).toBeNull();
    expect(outsiderView).toHaveLength(0);

    // Claim -> reject with reason -> pending again with reason retained.
    expect(
      (
        await memberOne.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error,
    ).toBeNull();
    // A second claim while already claimed is an invalid transition.
    expect(
      (
        await memberOne.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_PENDING');
    expect(
      (
        await memberTwo.client.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: 'not received',
        })
      ).error?.message,
    ).toContain('NOT_PAYMENT_CONFIRMER');
    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: '   ',
        })
      ).error?.message,
    ).toContain('INVALID_REJECTION_REASON');
    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: 'amount did not arrive',
        })
      ).error,
    ).toBeNull();
    const { data: rejectedRow } = await organizer.client
      .from('contributions')
      .select('status, reject_reason, rejected_at, claimed_at')
      .eq('id', memberOneContribution)
      .single();
    expect(rejectedRow?.status).toBe('pending');
    expect(rejectedRow?.reject_reason).toBe('amount did not arrive');
    expect(rejectedRow?.rejected_at).not.toBeNull();
    expect(rejectedRow?.claimed_at).toBeNull();
    // Rejecting a pending (already returned) contribution is invalid too.
    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: 'still not received',
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_CLAIMED');

    // Re-claim clears the rejection metadata; recipient confirms (concurrently twice).
    expect(
      (
        await memberOne.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error,
    ).toBeNull();
    const [firstConfirm, secondConfirm] = await Promise.all([
      memberOne.client.rpc('confirm_contribution', { p_contribution_id: memberOneContribution }),
      organizer.client.rpc('confirm_contribution', { p_contribution_id: memberOneContribution }),
    ]);
    expect(firstConfirm.error).toBeNull();
    expect(secondConfirm.error).toBeNull();
    const { data: confirmedRow } = await organizer.client
      .from('contributions')
      .select('status, reject_reason, confirmed_by')
      .eq('id', memberOneContribution)
      .single();
    expect(confirmedRow?.status).toBe('confirmed');
    expect(confirmedRow?.reject_reason).toBeNull();
    expect([memberOne.id, organizer.id]).toContain(confirmedRow?.confirmed_by);
    // Confirmed is terminal: neither re-claim nor reject is accepted.
    expect(
      (
        await memberOne.client.rpc('claim_contribution', {
          p_contribution_id: memberOneContribution,
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_PENDING');
    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: memberOneContribution,
          p_reason: 'too late',
        })
      ).error?.message,
    ).toContain('CONTRIBUTION_NOT_CLAIMED');

    // Finish round 1: claims in a non-active round are refused first.
    const roundTwoId = requireValue(rounds[1], 'round 2').id;
    const roundTwoMemberOne = await contributionIdFor(organizer.client, roundTwoId, memberOne.id);
    expect(
      (await memberOne.client.rpc('claim_contribution', { p_contribution_id: roundTwoMemberOne }))
        .error?.message,
    ).toContain('CONTRIBUTION_ROUND_NOT_ACTIVE');

    for (const actor of [organizer, memberTwo]) {
      const id = await contributionIdFor(organizer.client, roundOneId, actor.id);
      expect(
        (await actor.client.rpc('claim_contribution', { p_contribution_id: id })).error,
      ).toBeNull();
      expect(
        (await organizer.client.rpc('confirm_contribution', { p_contribution_id: id })).error,
      ).toBeNull();
    }

    const { data: afterRoundOne } = await organizer.client
      .from('rounds')
      .select('round_number, status')
      .eq('gamiya_id', gamiyaId)
      .order('round_number');
    expect(afterRoundOne?.map((round) => round.status)).toEqual([
      'completed',
      'active',
      'upcoming',
    ]);

    // Complete the remaining rounds; the gamiya completes after the last one.
    const remainingRounds = rounds.slice(1);
    for (const [roundIndex, round] of remainingRounds.entries()) {
      const isFinalRound = roundIndex === remainingRounds.length - 1;
      for (const actor of actors) {
        const id = await contributionIdFor(organizer.client, round.id, actor.id);
        expect(
          (await actor.client.rpc('claim_contribution', { p_contribution_id: id })).error,
        ).toBeNull();
        if (isFinalRound && actor.id === memberTwo.id) {
          // Concurrent double-confirm on the very last contribution must
          // advance the gamiya exactly once.
          const [a, b] = await Promise.all([
            organizer.client.rpc('confirm_contribution', { p_contribution_id: id }),
            memberTwo.client.rpc('confirm_contribution', { p_contribution_id: id }),
          ]);
          expect(a.error).toBeNull();
          expect(b.error).toBeNull();
        } else {
          expect(
            (await organizer.client.rpc('confirm_contribution', { p_contribution_id: id })).error,
          ).toBeNull();
        }
      }
      void byId;
    }

    // Exactly-once progression events in the audit log.
    for (const [eventType, expected] of [
      ['round_completed', 3],
      ['round_activated', 2],
      ['gamiya_completed', 1],
    ] as const) {
      const { data: events, error: eventsError } = await organizer.client
        .from('activity_events')
        .select('id')
        .eq('gamiya_id', gamiyaId)
        .eq('event_type', eventType);
      expect(eventsError).toBeNull();
      expect(events).toHaveLength(expected);
    }

    const { data: finalGamiya } = await organizer.client
      .from('gamiyas')
      .select('status')
      .eq('id', gamiyaId)
      .single();
    expect(finalGamiya?.status).toBe('completed');
    const { data: finalRounds } = await organizer.client
      .from('rounds')
      .select('status')
      .eq('gamiya_id', gamiyaId);
    expect(finalRounds?.every((round) => round.status === 'completed')).toBe(true);

    const { data: noDues, error: noDuesError } = await memberOne.client.rpc('my_dues');
    expect(noDuesError).toBeNull();
    expect(noDues).toHaveLength(0);
  });
});
