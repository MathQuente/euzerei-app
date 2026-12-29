part of 'session_cubit.dart';

abstract class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

class SessionChecking extends SessionState {
  const SessionChecking();
}

class SessionOffline extends SessionState {
  const SessionOffline(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class SessionSignedOut extends SessionState {
  const SessionSignedOut({this.notice, this.isError = false});

  final String? notice;
  final bool isError;

  @override
  List<Object?> get props => [notice, isError];
}

class SessionGuest extends SessionState {
  const SessionGuest();
}

class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.user);

  final UserEntity user;

  @override
  List<Object?> get props => [user];
}
