part of 'feedback_form_bloc.dart';

sealed class FeedbackFormEvent {
  const FeedbackFormEvent();
}

/// Clears everything so the next person never sees the previous entry.
class DraftStarted extends FeedbackFormEvent {
  const DraftStarted();
}

class SubmitterChanged extends FeedbackFormEvent {
  const SubmitterChanged({this.name, this.email, this.contact});
  final String? name;
  final String? email;
  final String? contact;
}

class BugChanged extends FeedbackFormEvent {
  const BugChanged({
    this.title,
    this.description,
    this.category,
    this.severity,
    this.userDevice,
  });
  final String? title;
  final String? description;
  final BugCategory? category;
  final BugSeverity? severity;
  final String? userDevice;
}

/// The user pressed "Continue" on a step.
class StepContinueRequested extends FeedbackFormEvent {
  const StepContinueRequested(this.step);
  final FormStep step;
}

class MediaPickRequested extends FeedbackFormEvent {
  const MediaPickRequested(this.source);
  final MediaSource source;
}

class LostMediaRecoveryRequested extends FeedbackFormEvent {
  const LostMediaRecoveryRequested();
}

class AttachmentRemoved extends FeedbackFormEvent {
  const AttachmentRemoved(this.attachment);
  final DraftAttachment attachment;
}

class FeedbackSubmitted extends FeedbackFormEvent {
  const FeedbackSubmitted(this.ownerId);
  final String ownerId;
}
