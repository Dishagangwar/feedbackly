import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_logger.dart';
import '../../data/database_service.dart';
import '../../data/models.dart';
import '../../services/auth_service.dart';
import '../../services/owner_store.dart';

sealed class AuthEvent {
  const AuthEvent();
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested();
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthChecking extends AuthState {
  const AuthChecking();
}

class Unauthenticated extends AuthState {
  const Unauthenticated({
    this.busy = false,
    this.error,
    this.boundEmail,
    this.configured = true,
  });

  final bool busy;
  final String? error;

  /// Masked address of the account this device is registered to.
  final String? boundEmail;
  final bool configured;

  @override
  List<Object?> get props => [busy, error, boundEmail, configured];
}

class Authenticated extends AuthState {
  const Authenticated(this.owner);

  final DeviceOwner owner;

  @override
  List<Object?> get props => [owner];
}

/// Enforces that only the bound device owner can use the app.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._auth,
    required this._ownerStore,
    required this._database,
  }) : super(const AuthChecking()) {
    // One handler with droppable(): repeated taps cannot start parallel flows.
    on<AuthEvent>(
      (event, emit) => switch (event) {
        AuthStarted() => _onStarted(emit),
        AuthSignInRequested() => _onSignIn(emit),
        AuthSignOutRequested() => _onSignOut(emit),
      },
      transformer: droppable(),
    );
  }

  final AuthService _auth;
  final OwnerStore _ownerStore;
  final DatabaseService _database;

  Future<void> _onStarted(Emitter<AuthState> emit) async {
    try {
      final bound = await _ownerStore.read();
      final user = _auth.currentUser;
      if (user != null && bound?.uid == user.uid) {
        await _database.upsertOwner(user);
        emit(Authenticated(user));
        return;
      }
      if (user != null) await _auth.signOut();
      emit(_signedOut(bound));
    } catch (e, stack) {
      AppLogger.error('Session restore failed', e, stack);
      emit(const Unauthenticated(error: 'Could not restore your session.'));
    }
  }

  Future<void> _onSignIn(Emitter<AuthState> emit) async {
    DeviceOwner? bound;
    try {
      bound = await _ownerStore.read();
      emit(_signedOut(bound, busy: true));
      final user = await _auth.signInWithGoogle();
      if (bound != null && bound.uid != user.uid) {
        await _auth.signOut();
        emit(
          _signedOut(
            bound,
            error: 'This account is not the owner of this device.',
          ),
        );
        return;
      }
      await _database.upsertOwner(user);
      await _ownerStore.bind(user);
      emit(Authenticated(user));
    } on AuthFailure catch (e) {
      emit(_signedOut(bound, error: e.cancelled ? null : e.message));
    } catch (e, stack) {
      AppLogger.error('Sign-in failed', e, stack);
      emit(_signedOut(bound, error: 'Something went wrong. Please try again.'));
    }
  }

  Future<void> _onSignOut(Emitter<AuthState> emit) async {
    try {
      await _auth.signOut();
    } catch (e, stack) {
      AppLogger.error('Sign-out failed', e, stack);
    }
    // The binding is kept on purpose: signing out must not free the device.
    emit(_signedOut(await _ownerStore.read()));
  }

  Unauthenticated _signedOut(
    DeviceOwner? bound, {
    bool busy = false,
    String? error,
  }) => Unauthenticated(
    busy: busy,
    error: error,
    boundEmail: bound == null ? null : maskEmail(bound.email),
    configured: _auth.isConfigured,
  );

  static String maskEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return '***';
    return '${email[0]}***${email.substring(at)}';
  }
}
