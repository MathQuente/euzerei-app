part of 'auth_bloc.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading([this.provider]);

  /// `null` quando o pedido veio do formulário.
  final AuthProvider? provider;

  @override
  List<Object?> get props => [provider];
}

class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.user);

  final UserEntity user;

  @override
  List<Object?> get props => [user];
}

class AuthRegistrationSent extends AuthState {
  const AuthRegistrationSent(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

class AuthResetSent extends AuthState {
  const AuthResetSent(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

class AuthTermsRequired extends AuthState {
  const AuthTermsRequired(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends AuthState {
  const AuthFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthWrongCredentials extends AuthFailure {
  const AuthWrongCredentials(super.message);
}

/// Conta suspensa: o aviso fica na tela, com o link do suporte.
class AuthSuspended extends AuthFailure {
  const AuthSuspended(super.message);
}
