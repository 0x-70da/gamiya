import { createClient, type SupabaseClient } from '@supabase/supabase-js';

export type DeleteAccountDeps = {
  serviceClient: SupabaseClient;
  verifyUser: (jwt: string) => Promise<string | null>;
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

/// Deletion is blocked while the user organizes any unfinished (draft or
/// active) gamiya: an active one would lose its organizer mid-flight, and a
/// draft would be orphaned with no one able to manage or cancel it.
export function canDeleteAccount(unfinishedOrganizerGamiyas: number): boolean {
  return unfinishedOrganizerGamiyas === 0;
}

export async function handleRequest(
  req: Request,
  deps: DeleteAccountDeps,
): Promise<Response> {
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'method_not_allowed' }, 405);
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  if (!bearer) return jsonResponse({ error: 'missing_authorization' }, 401);

  const userId = await deps.verifyUser(bearer);
  if (!userId) return jsonResponse({ error: 'invalid_authorization' }, 401);

  const { count, error: countError } = await deps.serviceClient
    .from('gamiyas')
    .select('id', { count: 'exact', head: true })
    .eq('organizer_id', userId)
    .in('status', ['draft', 'active']);
  if (countError) return jsonResponse({ error: 'lookup_failed' }, 500);
  if (!canDeleteAccount(count ?? 0)) {
    return jsonResponse({ error: 'ACCOUNT_HAS_ACTIVE_GAMIYA' }, 409);
  }

  const client = deps.serviceClient;
  const { error: profileError } = await client
    .from('profiles')
    .update({ display_name: 'Deleted user', phone: null })
    .eq('id', userId);
  if (profileError) return jsonResponse({ error: 'anonymize_failed' }, 500);

  // Check every cleanup write: a failure here must surface (and stay
  // retryable) instead of silently leaving personal rows behind a ban.
  const cleanupTables = [
    'device_tokens',
    'notification_preferences',
    'notifications',
  ] as const;
  for (const table of cleanupTables) {
    const { error: cleanupError } = await client
      .from(table)
      .delete()
      .eq('user_id', userId);
    if (cleanupError) return jsonResponse({ error: 'cleanup_failed' }, 500);
  }

  const { error: banError } = await client.auth.admin.updateUserById(userId, {
    ban_duration: '876000h',
  });
  if (banError) return jsonResponse({ error: 'ban_failed' }, 500);

  // Best effort: revoking sessions after the ban (banning first keeps the
  // flow retryable if revocation hiccups). The client also signs out.
  try {
    const { error: revokeError } = await client.auth.admin.signOut(
      bearer,
      'global',
    );
    if (revokeError) {
      console.warn('delete-account: session revoke failed', revokeError.message);
    }
  } catch {
    // Access tokens expire on their own; the ban blocks re-authentication.
  }

  return jsonResponse({ deleted: true, anonymized: true });
}

if (import.meta.main) {
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  const serviceClient = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  Deno.serve((req) =>
    handleRequest(req, {
      serviceClient: serviceClient as unknown as SupabaseClient,
      verifyUser: async (jwt) => {
        const anonClient = createClient(
          supabaseUrl,
          Deno.env.get('SUPABASE_ANON_KEY') ?? '',
          {
            global: { headers: { Authorization: `Bearer ${jwt}` } },
            auth: { persistSession: false, autoRefreshToken: false },
          },
        );
        const { data } = await anonClient.auth.getUser(jwt);
        return data.user?.id ?? null;
      },
    })
  );
}
