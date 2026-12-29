part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested(this.params);

  final LoginParams params;

  @override
  List<Object?> get props => [params];
}

class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested(this.params);

  final RegisterParams params;

  @override
  List<Object?> get props => [params];
}

class AuthForgotPasswordRequested extends AuthEvent {
  const AuthForgotPasswordRequested(this.params);

  final ForgotPasswordParams params;

  @override
  List<Object?> get props => [params];
}

class AuthProviderRequested extends AuthEvent {
  const AuthProviderRequested(this.provider, {required this.acceptedTerms});

  final AuthProvider provider;
  final bool acceptedTerms;

  @override
  List<Object?> get props => [provider, acceptedTerms];
}

class AuthEdited extends AuthEvent {
  const AuthEdited();
}
