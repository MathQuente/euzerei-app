enum AuthProvider {
  google('Google'),
  discord('Discord');

  const AuthProvider(this.label);

  final String label;
}
