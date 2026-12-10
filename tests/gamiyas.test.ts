import { randomUUID } from 'node:crypto';

import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { afterEach, describe, expect, it } from 'vitest';

import { env } from './helpers/env.js';
import type { Database } from './types/database.js';

const options = { auth: { persistSession: false, autoRefreshToken: false } } as const;
const admin = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, options);
const userIds: string[] = [];
const gamiyaIds: string[] = [];

function requireValue<T>(value: T | null | undefined, label: string): T {
  if (value === null || value === undefined) {
    throw new Error(`Expected ${label} to be present.`);
  }
  return value;
}

async function createUser(label: string) {
  const password = `Mvp2-${randomUUID()}!`;
  const email = `mvp2-${label}-${randomUUID()}@example.com`;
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

async function createGamiya(client: SupabaseClient<Database>, maxMembers = 3) {
  const result = await client.rpc('create_gamiya', {
    p_name: '  Test Gamiya  ',
    p_contribution_amount: 250_000,
    p_frequency: 'monthly',
    p_start_date: '2027-01-15',
    p_payout_order_mode: 'manual',
    p_max_members: maxMembers,
  });
  if (result.data) gamiyaIds.push(result.data);
  return result;
}

afterEach(async () => {
  const expectedGamiyaCount = gamiyaIds.length;
  const { data: removedGamiyas, error: gamiyaCleanupError } = await admin
    .from('gamiyas')
    .delete()
    .in('id', gamiyaIds)
    .select('id');
  gamiyaIds.length = 0;
  if (gamiyaCleanupError) {
    throw new Error('Failed to clean up test-owned gamiyas.', { cause: gamiyaCleanupError });
  }
  if ((removedGamiyas?.length ?? 0) !== expectedGamiyaCount) {
    throw new Error('Test cleanup did not remove every gamiya ID created by this test.');
  }
  const results = await Promise.all(userIds.map((id) => admin.auth.admin.deleteUser(id)));
  const deletedUserIds = [...userIds];
  userIds.length = 0;
  const errors = results.flatMap(({ error }) => (error ? [error] : []));
  if (errors.length > 0) throw new AggregateError(errors, 'Failed to clean up MVP 2 users.');
  const remainingUsers = await Promise.all(
    deletedUserIds.map(async (id) => {
      const { error } = await admin.auth.admin.getUserById(id);
      return error ? null : id;
    }),
  );
  if (remainingUsers.some((id) => id !== null)) {
    throw new Error('Test cleanup left an Auth user that it created.');
  }
});

describe('MVP 2 gamiya membership RPCs', () => {
  it('creates, edits, invites, joins, reads live membership, removes, and cancels drafts', async () => {
    const organizer = await createUser('organizer');
    const member = await createUser('member');
    const outsider = await createUser('outsider');

    const { data: gamiyaId, error: createError } = await createGamiya(organizer.client);
    expect(createError).toBeNull();
    const id = requireValue(gamiyaId, 'created gamiya id');

    const { data: ownerRows, error: ownerReadError } = await organizer.client
      .from('gamiyas')
      .select('name, status, contribution_amount')
      .eq('id', id);
    expect(ownerReadError).toBeNull();
    expect(ownerRows).toEqual([
      { name: 'Test Gamiya', status: 'draft', contribution_amount: 250_000 },
    ]);

    const { data: outsiderRows, error: outsiderReadError } = await outsider.client
      .from('gamiyas')
      .select('*')
      .eq('id', id);
    expect(outsiderReadError).toBeNull();
    expect(outsiderRows).toEqual([]);

    const { error: directInsertError } = await organizer.client.from('memberships').insert({
      gamiya_id: id,
      user_id: outsider.id,
      role: 'member',
    });
    expect(directInsertError?.code).toBe('42501');

    const { error: memberUpdateError } = await organizer.client.rpc('update_gamiya_draft', {
      p_gamiya_id: id,
      p_name: 'Edited Test',
      p_contribution_amount: 300_000,
      p_frequency: 'weekly',
      p_start_date: '2027-02-01',
      p_payout_order_mode: 'random',
      p_max_members: 3,
    });
    expect(memberUpdateError).toBeNull();

    const { data: code, error: createInviteError } = await organizer.client.rpc('create_invite', {
      p_gamiya_id: id,
    });
    expect(createInviteError).toBeNull();
    const inviteCode = requireValue(code, 'invite code');
    expect(inviteCode).toMatch(/^[A-HJ-NP-Z2-9]{8}$/);

    const { data: joinedId, error: joinError } = await member.client.rpc('join_gamiya', {
      p_code: inviteCode,
    });
    expect(joinError).toBeNull();
    expect(joinedId).toBe(id);

    const { data: memberRows, error: memberReadError } = await organizer.client
      .from('memberships')
      .select('user_id, role')
      .eq('gamiya_id', id);
    expect(memberReadError).toBeNull();
    expect(memberRows).toHaveLength(2);
    expect(memberRows?.map((row) => row.user_id)).toContain(member.id);

    const { data: coProfile, error: coProfileError } = await member.client
      .from('profiles')
      .select('display_name')
      .eq('id', organizer.id);
    expect(coProfileError).toBeNull();
    expect(coProfile).toEqual([{ display_name: 'organizer User' }]);

    const { error: duplicateJoinError } = await member.client.rpc('join_gamiya', {
      p_code: inviteCode,
    });
    expect(duplicateJoinError?.message).toContain('ALREADY_MEMBER');

    const { data: inviteRows, error: inviteReadError } = await member.client
      .from('invites')
      .select('*')
      .eq('gamiya_id', id);
    expect(inviteReadError).toBeNull();
    expect(inviteRows).toEqual([]);

    const { error: removeError } = await organizer.client.rpc('remove_member', {
      p_gamiya_id: id,
      p_user_id: member.id,
    });
    expect(removeError).toBeNull();

    const { error: cancelError } = await organizer.client.rpc('cancel_gamiya', {
      p_gamiya_id: id,
    });
    expect(cancelError).toBeNull();
    const { data: finalRows } = await organizer.client
      .from('gamiyas')
      .select('status')
      .eq('id', id);
    expect(finalRows).toEqual([{ status: 'cancelled' }]);
  });

  it('rejects invalid input, unauthorized actions, expired and revoked codes, and full groups', async () => {
    const organizer = await createUser('organizer');
    const member = await createUser('member');
    const outsider = await createUser('outsider');
    const fourth = await createUser('fourth');

    const { error: invalidName } = await organizer.client.rpc('create_gamiya', {
      p_name: '   ',
      p_contribution_amount: 100,
      p_frequency: 'weekly',
      p_start_date: '2027-01-01',
      p_payout_order_mode: 'manual',
      p_max_members: 3,
    });
    expect(invalidName?.message).toContain('INVALID_GAMIYA_NAME');

    const { data: firstId, error: firstError } = await createGamiya(organizer.client, 3);
    expect(firstError).toBeNull();
    const id = requireValue(firstId, 'created gamiya id');
    const { data: expiredCode, error: expiredCreateError } = await organizer.client.rpc(
      'create_invite',
      {
        p_gamiya_id: id,
        p_expires_at: '2000-01-01T00:00:00Z',
      },
    );
    expect(expiredCreateError?.message).toContain('INVALID_INVITE_EXPIRY');
    expect(expiredCode).toBeNull();

    const { data: revokedCode, error: revokedCreateError } = await organizer.client.rpc(
      'create_invite',
      {
        p_gamiya_id: id,
      },
    );
    expect(revokedCreateError).toBeNull();
    const inviteCode = requireValue(revokedCode, 'created invite code');
    const { data: inviteRows } = await organizer.client
      .from('invites')
      .select('id')
      .eq('code', inviteCode);
    const inviteId = requireValue(inviteRows?.[0]?.id, 'invite id');
    const { error: revokeError } = await organizer.client.rpc('revoke_invite', {
      p_invite_id: inviteId,
    });
    expect(revokeError).toBeNull();
    const { error: revokedJoinError } = await member.client.rpc('join_gamiya', {
      p_code: inviteCode,
    });
    expect(revokedJoinError?.message).toContain('INVALID_INVITE');

    const { data: capacityCode, error: capacityCreateError } = await organizer.client.rpc(
      'create_invite',
      {
        p_gamiya_id: id,
      },
    );
    expect(capacityCreateError).toBeNull();
    const fullInviteCode = requireValue(capacityCode, 'capacity invite code');
    expect((await member.client.rpc('join_gamiya', { p_code: fullInviteCode })).error).toBeNull();
    const { error: secondJoinError } = await outsider.client.rpc('join_gamiya', {
      p_code: fullInviteCode,
    });
    expect(secondJoinError).toBeNull();
    const { error: fullGroupError } = await fourth.client.rpc('join_gamiya', {
      p_code: fullInviteCode,
    });
    expect(fullGroupError?.message).toContain('GAMIYA_FULL');

    const { data: anotherId, error: anotherError } = await createGamiya(organizer.client);
    expect(anotherError).toBeNull();
    const otherId = requireValue(anotherId, 'another gamiya id');
    const { error: outsiderUpdateError } = await outsider.client.rpc('update_gamiya_draft', {
      p_gamiya_id: otherId,
      p_name: 'Hijack',
      p_contribution_amount: 100,
      p_frequency: 'weekly',
      p_start_date: '2027-01-01',
      p_payout_order_mode: 'manual',
      p_max_members: 3,
    });
    expect(outsiderUpdateError?.message).toContain('NOT_ORGANIZER');

    const { error: anonymousError } = await createClient<Database>(
      env.SUPABASE_URL,
      env.SUPABASE_PUBLISHABLE_KEY,
      options,
    ).rpc('create_gamiya', {
      p_name: 'Anon',
      p_contribution_amount: 100,
      p_frequency: 'weekly',
      p_start_date: '2027-01-01',
      p_payout_order_mode: 'manual',
      p_max_members: 3,
    });
    expect(anonymousError).not.toBeNull();
  });

  it('scopes reads by role and enforces member and outsider action boundaries', async () => {
    const organizer = await createUser('organizer');
    const member = await createUser('member');
    const outsider = await createUser('outsider');
    const anon = createClient<Database>(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, options);

    const { data: createdId, error: createError } = await createGamiya(organizer.client);
    expect(createError).toBeNull();
    const id = requireValue(createdId, 'created gamiya id');
    const { data: inviteCode, error: inviteError } = await organizer.client.rpc('create_invite', {
      p_gamiya_id: id,
    });
    expect(inviteError).toBeNull();
    const code = requireValue(inviteCode, 'created invite code');
    const { data: inviteRows } = await organizer.client
      .from('invites')
      .select('id')
      .eq('code', code);
    const inviteId = requireValue(inviteRows?.[0]?.id, 'invite id');

    expect((await member.client.rpc('join_gamiya', { p_code: code })).error).toBeNull();

    const memberMemberships = await member.client
      .from('memberships')
      .select('user_id')
      .eq('gamiya_id', id);
    expect(memberMemberships.error).toBeNull();
    expect(memberMemberships.data).toHaveLength(2);
    const memberInvites = await member.client.from('invites').select('*').eq('gamiya_id', id);
    expect(memberInvites.error).toBeNull();
    expect(memberInvites.data).toEqual([]);

    const outsiderReads = await Promise.all([
      outsider.client.from('gamiyas').select('*').eq('id', id),
      outsider.client.from('memberships').select('*').eq('gamiya_id', id),
      outsider.client.from('invites').select('*').eq('gamiya_id', id),
      outsider.client.from('activity_events').select('*').eq('gamiya_id', id),
    ]);
    for (const read of outsiderReads) {
      expect(read.error).toBeNull();
      expect(read.data).toEqual([]);
    }

    const anonymousReads = await Promise.all([
      anon.from('gamiyas').select('*').eq('id', id),
      anon.from('memberships').select('*').eq('gamiya_id', id),
      anon.from('invites').select('*').eq('gamiya_id', id),
      anon.from('activity_events').select('*').eq('gamiya_id', id),
    ]);
    for (const read of anonymousReads) expect(read.error?.code).toBe('42501');

    const { error: memberUpdateError } = await member.client.rpc('update_gamiya_draft', {
      p_gamiya_id: id,
      p_name: 'Member edit',
      p_contribution_amount: 100,
      p_frequency: 'weekly',
      p_start_date: '2027-01-01',
      p_payout_order_mode: 'manual',
      p_max_members: 3,
    });
    expect(memberUpdateError?.message).toContain('NOT_ORGANIZER');
    expect(
      (await member.client.rpc('create_invite', { p_gamiya_id: id })).error?.message,
    ).toContain('NOT_ORGANIZER');
    expect(
      (await outsider.client.rpc('revoke_invite', { p_invite_id: inviteId })).error?.message,
    ).toContain('NOT_ORGANIZER');
    expect(
      (await member.client.rpc('remove_member', { p_gamiya_id: id, p_user_id: outsider.id })).error
        ?.message,
    ).toContain('NOT_ORGANIZER');
    expect(
      (await outsider.client.rpc('cancel_gamiya', { p_gamiya_id: id })).error?.message,
    ).toContain('NOT_ORGANIZER');
    expect(
      (await organizer.client.rpc('leave_gamiya', { p_gamiya_id: id })).error?.message,
    ).toContain('ORGANIZER_CANNOT_LEAVE');
    expect(
      (await outsider.client.rpc('leave_gamiya', { p_gamiya_id: id })).error?.message,
    ).toContain('MEMBER_NOT_FOUND');

    expect((await member.client.rpc('leave_gamiya', { p_gamiya_id: id })).error).toBeNull();
    expect(
      (await organizer.client.rpc('revoke_invite', { p_invite_id: inviteId })).error,
    ).toBeNull();
    expect((await organizer.client.rpc('cancel_gamiya', { p_gamiya_id: id })).error).toBeNull();
  });
});
