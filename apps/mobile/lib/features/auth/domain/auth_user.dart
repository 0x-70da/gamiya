/// Authenticated account details exposed to the presentation layer.
class AuthUser {
  const new({required this.id, this.email});

  final String id;
  final String? email;
}
