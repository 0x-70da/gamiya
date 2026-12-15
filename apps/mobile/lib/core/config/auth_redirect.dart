/// Deep-link coordinates for Supabase Auth email links.
///
/// Confirmation emails redirect to `com.gamiya.app://auth/confirm`, which
/// Android routes into the app via the manifest intent-filter. The same URL
/// must be allowlisted in the Supabase project's Auth redirect URLs.
const authRedirectScheme = 'com.gamiya.app';
const authRedirectHost = 'auth';
const authRedirectPath = '/confirm';
const authRedirectUrl =
    '$authRedirectScheme://$authRedirectHost$authRedirectPath';

/// Whether [uri] is an auth confirmation deep link for this app.
///
/// Requires a PKCE `code` parameter and rejects implicit-flow fragment
/// tokens (`#access_token=...`): transplanted token pairs in crafted links
/// must never sign the user in (login CSRF).
bool isAuthRedirectUri(Uri uri) =>
    uri.scheme == authRedirectScheme &&
    uri.host == authRedirectHost &&
    uri.path == authRedirectPath &&
    uri.queryParameters.containsKey('code') &&
    !uri.fragment.contains('access_token');
