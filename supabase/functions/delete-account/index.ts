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

/// Deletion is blocked while the user organizes any active gamiya.
export function canDeleteAccount(activeOrganizerGamiyas: number): boolean {
  return activeOrganizerGamiyas === 0;
}

export async function handleRequest(
  req: Request,
  deps: DeleteAccountDeps,
): Promise<Response> {
  const authHeader = req.headers.get('Authorization') ?? '';
  const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  if (!bearer) return jsonResponse({ error: 'missing_authorization' }, 401);

  const userId = await deps.verifyUser(bearer);
  if (!userId) return jsonResponse({ error: 'invalid_authorization' }, 401);

  const { count, error: countError } = await deps.serviceClient
    .from('gamiyas')
    .select('id', { count: 'exact', head: true })
    .eq('organizer_id', userId)
    .eq('status', 'active');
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

  await client.from('device_tokens').delete().eq('user_id', userId);
  await client.from('notification_preferences').delete().eq('user_id', userId);
  await client.from('notifications').delete().eq('user_id', userId);

  const { error: banError } = await client.auth.admin.updateUserById(userId, {
    ban_duration: '876000h',
  });
  if (banError) return jsonResponse({ error: 'ban_failed' }, 500);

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
