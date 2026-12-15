import { assertEquals } from '@std/assert';

import {
  canDeleteAccount,
  handleRequest,
  type DeleteAccountDeps,
} from './index.ts';

class FakeQuery implements PromiseLike<{ data: null; error: null; count: number | null }> {
  constructor(
    private readonly store: {
      activeGamiyas: number;
      anonymized: boolean;
      banned: boolean;
      revoked: boolean;
      statusFilter: string[];
      deletedFrom: string[];
    },
    private readonly table: string,
  ) {}

  select(): FakeQuery {
    return this;
  }

  eq(): FakeQuery {
    return this;
  }

  in(column: string, values: unknown[]): FakeQuery {
    if (column === 'status') {
      this.store.statusFilter = values.map(String);
    }
    return this;
  }

  update(patch: Record<string, unknown>): FakeQuery {
    if (this.table === 'profiles' && patch.display_name === 'Deleted user') {
      this.store.anonymized = true;
    }
    return this;
  }

  delete(): FakeQuery {
    this.store.deletedFrom.push(this.table);
    return this;
  }

  then<TResult1, TResult2>(
    onfulfilled?: ((value: { data: null; error: null; count: number | null }) => TResult1 | PromiseLike<TResult1>) | null,
    onrejected?: ((reason: unknown) => TResult2 | PromiseLike<TResult2>) | null,
  ): PromiseLike<TResult1 | TResult2> {
    const count = this.table === 'gamiyas' ? this.store.activeGamiyas : null;
    return Promise.resolve({ data: null, error: null, count }).then(
      onfulfilled,
      onrejected,
    );
  }
}

function fakeDeps(
  store: {
    activeGamiyas: number;
    anonymized: boolean;
    banned: boolean;
    revoked: boolean;
    statusFilter: string[];
    deletedFrom: string[];
  },
): DeleteAccountDeps {
  const client = {
    from: (table: string) => new FakeQuery(store, table),
    auth: {
      admin: {
        updateUserById: () => {
          store.banned = true;
          return Promise.resolve({ data: null, error: null });
        },
        signOut: () => {
          store.revoked = true;
          return Promise.resolve({ data: null, error: null });
        },
      },
    },
  };
  return {
    serviceClient: client as unknown as DeleteAccountDeps['serviceClient'],
    verifyUser: (jwt: string) => Promise.resolve(jwt === 'good-jwt' ? 'user-1' : null),
  };
}

function request(authorization?: string): Request {
  return new Request('https://example/functions/v1/delete-account', {
    method: 'POST',
    headers: authorization ? { Authorization: authorization } : {},
  });
}

Deno.test('canDeleteAccount blocks unfinished organizer gamiyas', () => {
  assertEquals(canDeleteAccount(0), true);
  assertEquals(canDeleteAccount(1), false);
  assertEquals(canDeleteAccount(3), false);
});

Deno.test('handler requires a valid user JWT', async () => {
  const store = { activeGamiyas: 0, anonymized: false, banned: false, revoked: false, statusFilter: [] as string[], deletedFrom: [] as string[] };
  const deps = fakeDeps(store);
  assertEquals((await handleRequest(request(), deps)).status, 401);
  assertEquals((await handleRequest(request('Bearer bad'), deps)).status, 401);
  assertEquals(store.anonymized, false);
});

Deno.test('handler blocks deletion with an active gamiya', async () => {
  const store = { activeGamiyas: 1, anonymized: false, banned: false, revoked: false, statusFilter: [] as string[], deletedFrom: [] as string[] };
  const deps = fakeDeps(store);
  const res = await handleRequest(request('Bearer good-jwt'), deps);
  assertEquals(res.status, 409);
  // Drafts block too (no orphaned draft gamiyas), not only actives.
  assertEquals(store.statusFilter, ['draft', 'active']);
  assertEquals(store.anonymized, false);
  assertEquals(store.banned, false);
});

Deno.test('handler anonymizes, cleans tokens, and bans otherwise', async () => {
  const store = { activeGamiyas: 0, anonymized: false, banned: false, revoked: false, statusFilter: [] as string[], deletedFrom: [] as string[] };
  const deps = fakeDeps(store);
  const res = await handleRequest(request('Bearer good-jwt'), deps);
  assertEquals(res.status, 200);
  assertEquals(store.anonymized, true);
  assertEquals(store.banned, true);
  assertEquals(store.revoked, true);
  assertEquals(store.deletedFrom.includes('device_tokens'), true);
});

Deno.test('handler rejects non-POST requests', async () => {
  const store = { activeGamiyas: 0, anonymized: false, banned: false, revoked: false, statusFilter: [] as string[], deletedFrom: [] as string[] };
  const deps = fakeDeps(store);
  const res = await handleRequest(
    new Request('https://example/functions/v1/delete-account', {
      method: 'GET',
      headers: { Authorization: 'Bearer good-jwt' },
    }),
    deps,
  );
  assertEquals(res.status, 405);
  assertEquals(store.anonymized, false);
  assertEquals(store.banned, false);
});
