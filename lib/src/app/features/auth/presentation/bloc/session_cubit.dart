import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/errors/errors.dart';
import '../../../../../core/interfaces/usecase_interface.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';

part 'session_state.dart';

/// Quem está usando o app. Vive enquanto o app estiver aberto.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required RestoreSessionUsecase restoreSession,
    required LogoutUsecase logout,
    required Stream<void> expired,
  })  : _restoreSession = restoreSession,
        _logout = logout,
        super(const SessionChecking()) {
    _expired = expired.listen((_) => _onExpired());
  }

  static const endedNotice = 'Sua sessão terminou. Entre de novo.';

  final RestoreSessionUsecase _restoreSession;
  final LogoutUsecase _logout;
  late final StreamSubscription<void> _expired;
  bool _endedWhileChecking = false;

  Future<void> restore() async {
    _endedWhileChecking = false;
    emit(const SessionChecking());
    final result = await _restoreSession(NoParams());
    if (isClosed || state is! SessionChecking) return;
    result.fold(
      (user) => emit(SessionSignedIn(user)),
      (error) {
        final failure = error as BaseException;
        final status = failure.statusCode;
        final message = failure.message;
        if (status == 401) {
          emit(SessionSignedOut(
            notice: _endedWhileChecking ? endedNotice : null,
          ));
        } else if (status == 403) {
          emit(SessionSignedOut(notice: message, isError: true));
        } else {
          emit(SessionOffline(message));
        }
      },
    );
  }

  /// Com a pessoa logada, o 401 do `/users/me` encerra a sessão pelo stream
  /// [expired]; falha de rede não muda nada.
  Future<void> check() async {
    if (state is! SessionSignedIn) return;
    final result = await _restoreSession(NoParams());
    if (isClosed || state is! SessionSignedIn) return;
    result.fold(
      (user) => emit(SessionSignedIn(user)),
      (error) {
        if ((error as BaseException).statusCode == 401) {
          emit(const SessionSignedOut(notice: endedNotice));
        }
      },
    );
  }

  void signedIn(UserEntity user) => emit(SessionSignedIn(user));

  void continueAsGuest() => emit(const SessionGuest());

  void showSignIn() => emit(const SessionSignedOut());

  Future<void> logout() async {
    final result = await _logout(NoParams());
    // Se o aparelho não apagou a sessão, dizer que saiu seria mentira.
    if (result.isSuccess()) emit(const SessionSignedOut());
  }

  void _onExpired() {
    if (state is SessionChecking) {
      _endedWhileChecking = true;
    } else if (state is SessionSignedIn) {
      emit(const SessionSignedOut(notice: endedNotice));
    }
  }

  @override
  Future<void> close() {
    _expired.cancel();
    return super.close();
  }
}
