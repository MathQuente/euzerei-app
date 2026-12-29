class Env {
  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://euzereiapp.vercel.app/api',
  );

  /// Cliente OAuth **web** do backend que o app chama: o token do Google sai
  /// emitido para ele. É um identificador público.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '943473641536-o2bkekb7h8ouqtl34fkapgut8l26uhue.apps.googleusercontent.com',
  );
}
