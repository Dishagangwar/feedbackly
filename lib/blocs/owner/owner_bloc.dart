import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_logger.dart';
import '../../data/database_service.dart';
import '../../data/models.dart';
import '../../services/biometric_service.dart';
import '../../services/export_service.dart';

sealed class OwnerEvent {
  const OwnerEvent();
}

class OwnerPanelOpened extends OwnerEvent {
  const OwnerPanelOpened();
}

class ExportRequested extends OwnerEvent {
  const ExportRequested();
}

class OwnerSignOutRequested extends OwnerEvent {
  const OwnerSignOutRequested();
}

enum OwnerStatus {
  idle,
  verifying,
  exporting,
  exported,
  signOutApproved,
  failed,
}

class OwnerState extends Equatable {
  const OwnerState({this.status = OwnerStatus.idle, this.count, this.message});

  final OwnerStatus status;
  final int? count;
  final String? message;

  bool get busy =>
      status == OwnerStatus.verifying || status == OwnerStatus.exporting;

  OwnerState to(OwnerStatus status, {int? count, String? message}) =>
      OwnerState(status: status, count: count ?? this.count, message: message);

  @override
  List<Object?> get props => [status, count, message];
}

/// Owner-only actions. Each sensitive action needs a fresh device verification.
class OwnerBloc extends Bloc<OwnerEvent, OwnerState> {
  OwnerBloc({
    required this._owner,
    required this._database,
    required this._biometrics,
    required this._exporter,
  }) : super(const OwnerState()) {
    on<OwnerEvent>(
      (event, emit) => switch (event) {
        OwnerPanelOpened() => _onOpened(emit),
        ExportRequested() => _onExport(emit),
        OwnerSignOutRequested() => _onSignOut(emit),
      },
      transformer: sequential(),
    );
  }

  final DeviceOwner _owner;
  final DatabaseService _database;
  final BiometricService _biometrics;
  final ExportService _exporter;

  Future<void> _onOpened(Emitter<OwnerState> emit) async {
    try {
      emit(
        state.to(
          OwnerStatus.idle,
          count: await _database.countFeedback(_owner.uid),
        ),
      );
    } catch (e, stack) {
      AppLogger.error('Count failed', e, stack);
      emit(state.to(OwnerStatus.failed, message: 'Could not read feedback.'));
    }
  }

  Future<void> _onExport(Emitter<OwnerState> emit) async {
    try {
      if (!await _verify('Verify your identity to export feedback', emit)) {
        return;
      }
      emit(state.to(OwnerStatus.exporting));
      final result = await _exporter.exportCsv(_owner);
      emit(
        state.to(
          OwnerStatus.exported,
          count: result.count,
          message: result.displayPath,
        ),
      );
    } catch (e, stack) {
      AppLogger.error('Export failed', e, stack);
      emit(state.to(OwnerStatus.failed, message: 'Export failed. Try again.'));
    }
  }

  Future<void> _onSignOut(Emitter<OwnerState> emit) async {
    try {
      if (await _verify('Verify your identity to sign out', emit)) {
        emit(state.to(OwnerStatus.signOutApproved));
      }
    } catch (e, stack) {
      AppLogger.error('Verification failed', e, stack);
      emit(state.to(OwnerStatus.failed, message: 'Could not verify identity.'));
    }
  }

  Future<bool> _verify(String reason, Emitter<OwnerState> emit) async {
    emit(state.to(OwnerStatus.verifying));
    switch (await _biometrics.verifyOwner(reason)) {
      case Verified():
        return true;
      case NotVerified(:final message):
        emit(state.to(OwnerStatus.failed, message: message));
        return false;
    }
  }
}
