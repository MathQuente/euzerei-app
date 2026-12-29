class RegisterParams {
  RegisterParams({
    this.email = '',
    this.password = '',
    this.acceptedTerms = false,
  });

  String email;
  String password;
  bool acceptedTerms;

  static RegisterParams empty() => RegisterParams();

  void setEmail(String value) => email = value.trim();
  void setPassword(String value) => password = value;
  void setAcceptedTerms(bool value) => acceptedTerms = value;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'acceptedTerms': acceptedTerms,
      };
}
