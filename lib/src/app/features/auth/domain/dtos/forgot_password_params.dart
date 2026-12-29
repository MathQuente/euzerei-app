class ForgotPasswordParams {
  ForgotPasswordParams({this.email = ''});

  String email;

  static ForgotPasswordParams empty() => ForgotPasswordParams();

  void setEmail(String value) => email = value.trim();

  Map<String, dynamic> toJson() => {'email': email};
}
