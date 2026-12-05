import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_logger.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../services/device_info_service.dart';
import '../../services/feedback_repository.dart';
import '../../services/media_picker_service.dart';

part 'feedback_form_event.dart';
part 'feedback_form_state.dart';

/// Holds one draft across the user details, bug and media screens.
class FeedbackFormBloc extends Bloc<FeedbackFormEvent, FeedbackFormState> {
  FeedbackFormBloc({
    required this._repository,
    required this._picker,
    required this._deviceInfo,
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4,
       super(const FeedbackFormState(draftId: '')) {
    on<DraftStarted>(_onDraftStarted, transformer: restartable());
    on<SubmitterChanged>(_onSubmitterChanged);
    on<BugChanged>(_onBugChanged);
    on<StepContinueRequested>(_onContinue);
    on<MediaPickRequested>(_onPick, transformer: droppable());
    on<LostMediaRecoveryRequested>(_onRecover);
    on<AttachmentRemoved>(_onRemoved);
    on<FeedbackSubmitted>(_onSubmitted, transformer: droppable());
  }

  static const int maxAttachments = 5;
  static const int maxAttachmentBytes = 50 * 1024 * 1024;

  final FeedbackRepository _repository;
  final MediaPickerService _picker;
  final DeviceInfoService _deviceInfo;
  final String Function() _newId;

  Future<void> _onDraftStarted(
    DraftStarted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(FeedbackFormState(draftId: _newId()));
    try {
      final device = await _deviceInfo.describe();
      if (!emit.isDone && state.bug.userDevice.isEmpty) {
        emit(state.copyWith(bug: state.bug.copyWith(userDevice: device)));
      }
    } catch (e, stack) {
      AppLogger.error('Device info unavailable', e, stack);
    }
  }

  void _onSubmitterChanged(
    SubmitterChanged event,
    Emitter<FeedbackFormState> emit,
  ) => emit(
    state.copyWith(
      submitter: state.submitter.copyWith(
        name: event.name,
        email: event.email,
        contact: event.contact,
      ),
    ),
  );

  void _onBugChanged(BugChanged event, Emitter<FeedbackFormState> emit) => emit(
    state.copyWith(
      bug: state.bug.copyWith(
        title: event.title,
        description: event.description,
        category: event.category,
        severity: event.severity,
        userDevice: event.userDevice,
      ),
    ),
  );

  void _onContinue(
    StepContinueRequested event,
    Emitter<FeedbackFormState> emit,
  ) {
    final valid = state.isValid(event.step);
    emit(
      state.copyWith(
        attemptedSteps: {...state.attemptedSteps, event.step},
        completedStep: valid ? event.step : null,
        continueCount: valid ? state.continueCount + 1 : null,
      ),
    );
  }

  Future<void> _onPick(
    MediaPickRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    if (state.attachments.length >= maxAttachments) {
      emit(
        state.copyWith(notice: 'You can attach up to $maxAttachments files.'),
      );
      return;
    }
    final draft = state.draftId;
    emit(state.copyWith(picking: true));
    try {
      final picked = await _picker.pick(event.source);
      // The draft may have been replaced while the picker was open.
      if (state.draftId != draft) return;
      _addAttachments(picked, emit);
    } catch (e, stack) {
      AppLogger.error('Media pick failed', e, stack);
      emit(state.copyWith(picking: false, notice: 'Could not add that media.'));
    }
  }

  Future<void> _onRecover(
    LostMediaRecoveryRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    try {
      final lost = await _picker.recoverLost();
      if (lost.isNotEmpty) _addAttachments(lost, emit);
    } catch (e, stack) {
      AppLogger.error('Lost media recovery failed', e, stack);
    }
  }

  void _addAttachments(
    List<DraftAttachment> picked,
    Emitter<FeedbackFormState> emit,
  ) {
    final attachments = [...state.attachments];
    String? notice;
    for (final item in picked) {
      if (item.sizeBytes > maxAttachmentBytes) {
        notice = 'Files over 50 MB were skipped.';
      } else if (attachments.length >= maxAttachments) {
        notice = 'Only $maxAttachments files can be attached.';
      } else if (!attachments.any((a) => a.path == item.path)) {
        attachments.add(item);
      }
    }
    emit(
      state.copyWith(attachments: attachments, picking: false, notice: notice),
    );
  }

  void _onRemoved(AttachmentRemoved event, Emitter<FeedbackFormState> emit) =>
      emit(
        state.copyWith(
          attachments: [...state.attachments]..remove(event.attachment),
        ),
      );

  Future<void> _onSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    if (state.status != SubmissionStatus.editing ||
        !FormStep.values.every(state.isValid)) {
      return;
    }
    emit(state.copyWith(status: SubmissionStatus.submitting));
    try {
      await _repository.submit(
        id: state.draftId,
        ownerId: event.ownerId,
        submitter: state.submitter,
        bug: state.bug,
        attachments: state.attachments,
      );
      emit(state.copyWith(status: SubmissionStatus.success));
    } catch (e, stack) {
      AppLogger.error('Submission failed', e, stack);
      emit(
        state.copyWith(
          status: SubmissionStatus.editing,
          notice: 'Could not save your feedback. Please try again.',
        ),
      );
    }
  }
}
