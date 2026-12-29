class LoginParams {
  LoginParams({this.email = '', this.password = ''});

  String email;
  String password;

  static LoginParams empty() => LoginParams();

  void setEmail(String value) => email = value.trim();
  void setPassword(String value) => password = value;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}
