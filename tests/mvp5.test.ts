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

// The DB arg is nullable server-side (null = no mute); current generated
// types mark it non-nullable, so assert the runtime contract explicitly.
const NO_MUTE = null as unknown as string;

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
  const password = `Mvp5-${randomUUID()}!`;
  const email = `mvp5-${label}-${randomUUID()}@example.com`;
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

async function notificationsFor(
  client: Client,
  userId: string,
  type: string,
  gamiyaId?: string,
): Promise<{ id: string; status: string }[]> {
  let query = client
    .from('notifications')
    .select('id, status')
    .eq('user_id', userId)
    .eq('type', type);
  if (gamiyaId) query = query.eq('gamiya_id', gamiyaId);
  const { data, error } = await query;
  expect(error).toBeNull();
  return data ?? [];
}

async function createStartedGamiya(
  organizer: Actor,
  members: Actor[],
  order: string[],
  startDate: string,
  label: string,
): Promise<string> {
  const { data, error } = await organizer.client.rpc('create_gamiya', {
    p_name: `MVP 5 ${label} test`,
    p_contribution_amount: 125_500,
    p_frequency: 'monthly',
    p_start_date: startDate,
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
  expect(
    (
      await organizer.client.rpc('reorder_payout', {
        p_gamiya_id: gamiyaId,
        p_user_ids: order,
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
    throw new Error('Failed to clean up test-owned MVP 5 gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('MVP 5 cleanup did not remove every test-owned gamiya.');
  }

  const deletedUserIds = [...userIds];
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 5 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('MVP 5 cleanup left an Auth user that it created.');
  }
});

describe('MVP 5 notifications and reminders', () => {
  it('creates event notifications, dedupes reminders, and dry-runs send-push', async () => {
    const organizer = await createUser('organizer');
    const memberOne = await createUser('member-one');
    const memberTwo = await createUser('member-two');
    const outsider = await createUser('outsider');
    const actors = [organizer, memberOne, memberTwo];

    // Preferences row is auto-created for every new profile.
    const { data: prefs, error: prefsError } = await memberOne.client
      .from('notification_preferences')
      .select('reminders_enabled')
      .eq('user_id', memberOne.id)
      .maybeSingle();
    expect(prefsError).toBeNull();
    expect(prefs?.reminders_enabled).toBe(true);

    // Token registration: happy path, invalid input, reassignment, unregister.
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: '  ',
          p_platform: 'android',
          p_locale: 'ar',
        })
      ).error?.message,
    ).toContain('INVALID_DEVICE_TOKEN');
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: 'tok-1',
          p_platform: 'windows',
          p_locale: 'ar',
        })
      ).error?.message,
    ).toContain('INVALID_PLATFORM');
    const deviceToken = `mvp5-token-${randomUUID()}`;
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: deviceToken,
          p_platform: 'android',
          p_locale: 'ar',
        })
      ).error,
    ).toBeNull();
    expect(
      (
        await organizer.client.rpc('register_device_token', {
          p_token: deviceToken,
          p_platform: 'android',
          p_locale: 'en',
        })
      ).error,
    ).toBeNull();

    // Group: recipient order is memberTwo, organizer, memberOne.
    const { data: gamiyaData, error: createError } = await organizer.client.rpc('create_gamiya', {
      p_name: 'MVP 5 notifications test',
      p_contribution_amount: 125_500,
      p_frequency: 'monthly',
      p_start_date: '2026-12-13',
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
      const { error: joinError } = await member.client.rpc('join_gamiya', {
        p_code: requireValue(inviteCode, 'invite code'),
      });
      expect(joinError).toBeNull();
    }
    expect(await notificationsFor(organizer.client, organizer.id, 'member_joined')).toHaveLength(2);
    expect(await notificationsFor(outsider.client, outsider.id, 'member_joined')).toHaveLength(0);

    const order = [memberTwo.id, organizer.id, memberOne.id];
    expect(
      (
        await organizer.client.rpc('reorder_payout', {
          p_gamiya_id: gamiyaId,
          p_user_ids: order,
        })
      ).error,
    ).toBeNull();
    expect(
      (await organizer.client.rpc('start_gamiya', { p_gamiya_id: gamiyaId })).error,
    ).toBeNull();

    for (const actor of actors) {
      expect(await notificationsFor(actor.client, actor.id, 'round_started')).toHaveLength(1);
    }
    expect(await notificationsFor(memberTwo.client, memberTwo.id, 'recipient_you')).toHaveLength(1);
    expect(await notificationsFor(memberOne.client, memberOne.id, 'recipient_you')).toHaveLength(0);

    // Reminders at injected Cairo times: due date 2026-12-13, Egypt is UTC+2 in December.
    const enqueue = async (pNow: string) => {
      const { data, error } = await admin.rpc('enqueue_due_reminders', { p_now: pNow });
      expect(error).toBeNull();
      return data;
    };
    // 2026-12-11 12:00 Cairo: two days before due date for all 3 round-1 payers.
    expect(await enqueue('2026-12-11T10:00:00Z')).toBe(3);
    // Re-running the same instant enqueues nothing (dedupe).
    expect(await enqueue('2026-12-11T10:00:00Z')).toBe(0);

    // Reminders disabled: memberTwo gets no d1 reminder; others do.
    expect(
      (
        await memberTwo.client.rpc('set_notification_preferences', {
          p_reminders_enabled: false,
          p_muted_until: NO_MUTE,
        })
      ).error,
    ).toBeNull();
    expect(await enqueue('2026-12-12T10:00:00Z')).toBe(2);
    expect(await notificationsFor(memberTwo.client, memberTwo.id, 'due_reminder')).toHaveLength(1);

    // Muted: re-enabling reminders alone still suppresses delivery.
    const muteUntil = new Date(Date.now() + 30 * 86_400_000).toISOString();
    expect(
      (
        await memberTwo.client.rpc('set_notification_preferences', {
          p_reminders_enabled: true,
          p_muted_until: muteUntil,
        })
      ).error,
    ).toBeNull();
    expect(await enqueue('2026-12-12T10:00:00Z')).toBe(0);

    // Unmuted again: the same instant now delivers memberTwo's d1 reminder.
    expect(
      (
        await memberTwo.client.rpc('set_notification_preferences', {
          p_reminders_enabled: true,
          p_muted_until: NO_MUTE,
        })
      ).error,
    ).toBeNull();
    expect(await enqueue('2026-12-12T10:00:00Z')).toBe(1);
    expect(await notificationsFor(memberTwo.client, memberTwo.id, 'due_reminder')).toHaveLength(2);

    // Due day before 09:00 Cairo: no d0 yet. At 09:00 Cairo: d0 for all 3.
    expect(await enqueue('2026-12-13T06:00:00Z')).toBe(0);
    expect(await enqueue('2026-12-13T07:00:00Z')).toBe(3);

    // Payment events fan out to organizer + recipient, then back to the payer.
    const { data: roundOne } = await organizer.client
      .from('rounds')
      .select('id')
      .eq('gamiya_id', gamiyaId)
      .eq('round_number', 1)
      .single();
    const roundOneId = requireValue(roundOne, 'round 1').id;
    const { data: memberOneContribution } = await organizer.client
      .from('contributions')
      .select('id')
      .eq('round_id', roundOneId)
      .eq('user_id', memberOne.id)
      .single();
    const contributionId = requireValue(memberOneContribution, 'contribution id').id;

    // Reassign the device token back to memberOne for the dry-run below.
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: deviceToken,
          p_platform: 'android',
          p_locale: 'ar',
        })
      ).error,
    ).toBeNull();

    expect(
      (await memberOne.client.rpc('claim_contribution', { p_contribution_id: contributionId }))
        .error,
    ).toBeNull();
    expect(await notificationsFor(organizer.client, organizer.id, 'payment_claimed')).toHaveLength(
      1,
    );
    expect(await notificationsFor(memberTwo.client, memberTwo.id, 'payment_claimed')).toHaveLength(
      1,
    );

    expect(
      (
        await organizer.client.rpc('reject_contribution', {
          p_contribution_id: contributionId,
          p_reason: 'amount did not arrive',
        })
      ).error,
    ).toBeNull();
    const rejected = await notificationsFor(memberOne.client, memberOne.id, 'payment_rejected');
    expect(rejected).toHaveLength(1);

    expect(
      (await memberOne.client.rpc('claim_contribution', { p_contribution_id: contributionId }))
        .error,
    ).toBeNull();
    expect(
      (await organizer.client.rpc('confirm_contribution', { p_contribution_id: contributionId }))
        .error,
    ).toBeNull();
    const confirmed = await notificationsFor(memberOne.client, memberOne.id, 'payment_confirmed');
    expect(confirmed).toHaveLength(1);
    const confirmedId = requireValue(confirmed[0], 'confirmed notification').id;

    // Dry-run send-push previews payloads without mutating delivery state.
    // Re-register first: the live dispatch may have pruned the fake token.
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: deviceToken,
          p_platform: 'android',
          p_locale: 'ar',
        })
      ).error,
    ).toBeNull();
    const dryRunResponse = await fetch(`${env.SUPABASE_URL}/functions/v1/send-push`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ notification_id: confirmedId, dry_run: true }),
    });
    expect(dryRunResponse.status).toBe(200);
    const dryRunBody = (await dryRunResponse.json()) as {
      dry_run: boolean;
      payloads: { token: string; title: string; data: Record<string, string> }[];
    };
    expect(dryRunBody.dry_run).toBe(true);
    expect(dryRunBody.payloads).toHaveLength(1);
    const firstPayload = requireValue(dryRunBody.payloads[0], 'dry-run payload');
    expect(firstPayload.title).toBe('تم تأكيد الدفع');
    expect(firstPayload.data.type).toBe('payment_confirmed');

    const { data: afterDryRun } = await memberOne.client
      .from('notifications')
      .select('status')
      .eq('id', confirmedId)
      .single();
    expect(afterDryRun?.status).toBe('pending');

    // Mark-read is owner-only and idempotent.
    expect(
      (await outsider.client.rpc('mark_notification_read', { p_notification_id: confirmedId }))
        .error?.message,
    ).toContain('NOTIFICATION_NOT_FOUND');
    expect(
      (await memberOne.client.rpc('mark_notification_read', { p_notification_id: confirmedId }))
        .error,
    ).toBeNull();
    expect(
      (await memberOne.client.rpc('mark_notification_read', { p_notification_id: confirmedId }))
        .error,
    ).toBeNull();

    // Overdue organizer alert the next Cairo morning for the 2 unconfirmed.
    expect(await enqueue('2026-12-14T07:00:00Z')).toBe(2);
    expect(
      await notificationsFor(organizer.client, organizer.id, 'overdue_organizer'),
    ).toHaveLength(2);
    // Same instant re-run: no duplicates.
    expect(await enqueue('2026-12-14T07:00:00Z')).toBe(0);

    // DST summer case (Egypt UTC+3): due 2027-07-13, two days before at
    // 2027-07-11T09:00Z is 12:00 Cairo, so d2 reminders fire for round 1.
    // (The still-active main gamiya also re-alerts its overdue rows that day.)
    const summerGamiyaId = await createStartedGamiya(
      organizer,
      [memberOne, memberTwo],
      [memberOne.id, organizer.id, memberTwo.id],
      '2027-07-13',
      'summer DST',
    );
    await enqueue('2027-07-11T09:00:00Z');
    expect(
      await notificationsFor(memberOne.client, memberOne.id, 'due_reminder', summerGamiyaId),
    ).toHaveLength(1);

    // DST transition case: due 2027-04-29 (before Egypt springs forward).
    // At 06:00Z Cairo is 08:00 (UTC+2): no d0 yet. At 07:00Z it is 09:00.
    const transitionGamiyaId = await createStartedGamiya(
      organizer,
      [memberOne, memberTwo],
      [memberOne.id, organizer.id, memberTwo.id],
      '2027-04-29',
      'DST transition',
    );
    await enqueue('2027-04-29T06:00:00Z');
    expect(
      await notificationsFor(memberOne.client, memberOne.id, 'due_reminder', transitionGamiyaId),
    ).toHaveLength(0);
    await enqueue('2027-04-29T07:00:00Z');
    expect(
      await notificationsFor(organizer.client, organizer.id, 'due_reminder', transitionGamiyaId),
    ).toHaveLength(1);

    // Unregister removes only the caller's token. Use a fresh token: the
    // live dispatch prunes the fake device token once FCM rejects it.
    const freshToken = `mvp5-token-unreg-${randomUUID()}`;
    expect(
      (
        await memberOne.client.rpc('register_device_token', {
          p_token: freshToken,
          p_platform: 'android',
          p_locale: 'ar',
        })
      ).error,
    ).toBeNull();
    expect(
      (await outsider.client.rpc('unregister_device_token', { p_token: freshToken })).error,
    ).toBeNull();
    const { data: tokens } = await memberOne.client
      .from('device_tokens')
      .select('token')
      .eq('token', freshToken);
    expect(tokens).toHaveLength(1);
    expect(
      (await memberOne.client.rpc('unregister_device_token', { p_token: freshToken })).error,
    ).toBeNull();
    const { data: tokensAfter } = await memberOne.client
      .from('device_tokens')
      .select('token')
      .eq('token', freshToken);
    expect(tokensAfter).toHaveLength(0);
  });
});
