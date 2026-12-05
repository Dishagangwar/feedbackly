part of 'feedback_form_bloc.dart';

enum FormStep { userDetails, bugDescription }

enum SubmissionStatus { editing, submitting, success }

class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    required this.draftId,
    this.submitter = const Submitter(),
    this.bug = const BugReport(),
    this.attachments = const [],
    this.status = SubmissionStatus.editing,
    this.attemptedSteps = const {},
    this.completedStep,
    this.continueCount = 0,
    this.picking = false,
    this.notice,
    this.noticeCount = 0,
  });

  /// Also the primary key of the saved entry, so a draft cannot be stored twice.
  final String draftId;
  final Submitter submitter;
  final BugReport bug;
  final List<DraftAttachment> attachments;
  final SubmissionStatus status;

  /// Steps where "Continue" was pressed; only these show validation errors.
  final Set<FormStep> attemptedSteps;

  /// Set, together with a new [continueCount], when a step passes validation.
  final FormStep? completedStep;
  final int continueCount;

  final bool picking;
  final String? notice;
  final int noticeCount;

  bool showErrors(FormStep step) => attemptedSteps.contains(step);

  bool isValid(FormStep step) => switch (step) {
    FormStep.userDetails =>
      Validators.name(submitter.name) == null &&
          Validators.email(submitter.email) == null &&
          Validators.contact(submitter.contact) == null,
    FormStep.bugDescription =>
      Validators.title(bug.title) == null &&
          Validators.description(bug.description) == null &&
          Validators.device(bug.userDevice) == null,
  };

  FeedbackFormState copyWith({
    Submitter? submitter,
    BugReport? bug,
    List<DraftAttachment>? attachments,
    SubmissionStatus? status,
    Set<FormStep>? attemptedSteps,
    FormStep? completedStep,
    int? continueCount,
    bool? picking,
    String? notice,
  }) => FeedbackFormState(
    draftId: draftId,
    submitter: submitter ?? this.submitter,
    bug: bug ?? this.bug,
    attachments: attachments ?? this.attachments,
    status: status ?? this.status,
    attemptedSteps: attemptedSteps ?? this.attemptedSteps,
    completedStep: completedStep ?? this.completedStep,
    continueCount: continueCount ?? this.continueCount,
    picking: picking ?? this.picking,
    notice: notice ?? this.notice,
    noticeCount: notice == null ? noticeCount : noticeCount + 1,
  );

  @override
  List<Object?> get props => [
    draftId,
    submitter,
    bug,
    attachments,
    status,
    attemptedSteps,
    completedStep,
    continueCount,
    picking,
    notice,
    noticeCount,
  ];
}
