import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/transitions.dart';
import '../../blocs/feedback_form/feedback_form_bloc.dart';
import '../../core/validators.dart';
import '../widgets/flow_scaffold.dart';
import '../widgets/labeled_field.dart';
import '../widgets/pickers.dart';
import 'media_screen.dart';

/// Screen 3: what went wrong.
class BugDescriptionScreen extends StatelessWidget {
  const BugDescriptionScreen({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (previous, current) =>
          previous.continueCount != current.continueCount &&
          current.completedStep == FormStep.bugDescription,
      listener: (context, state) =>
          Navigator.of(context)
              .push(slideFadeRoute<void>(MediaScreen(ownerId: ownerId))),
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final show = state.showErrors(FormStep.bugDescription);
        final bug = state.bug;
        return FlowScaffold(
          step: FlowStep.issue,
          title: 'What happened?',
          subtitle: 'The more detail, the faster it gets fixed.',
          actionLabel: 'Continue',
          onAction: () =>
              bloc.add(const StepContinueRequested(FormStep.bugDescription)),
          children: [
            LabeledField(
              label: 'Issue title',
              hint: 'e.g. App closes when I upload a photo',
              initialValue: bug.title,
              capitalization: TextCapitalization.sentences,
              maxLength: Validators.maxTitle,
              errorText: show ? Validators.title(bug.title) : null,
              onChanged: (v) => bloc.add(BugChanged(title: v)),
            ),
            CategoryPicker(
              selected: bug.category,
              onSelected: (v) => bloc.add(BugChanged(category: v)),
            ),
            SeverityPicker(
              selected: bug.severity,
              onSelected: (v) => bloc.add(BugChanged(severity: v)),
            ),
            LabeledField(
              label: 'Description',
              hint: 'Steps to reproduce, what you expected, what you saw',
              initialValue: bug.description,
              capitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              minLines: 5,
              maxLines: 10,
              maxLength: Validators.maxDescription,
              errorText: show ? Validators.description(bug.description) : null,
              onChanged: (v) => bloc.add(BugChanged(description: v)),
            ),
            LabeledField(
              // Rebuilds once if auto-detection finishes after this screen opens.
              key: ValueKey('device-${bug.userDevice.isEmpty}'),
              label: 'Device where it happened',
              icon: Icons.smartphone_outlined,
              initialValue: bug.userDevice,
              textInputAction: TextInputAction.done,
              errorText: show ? Validators.device(bug.userDevice) : null,
              onChanged: (v) => bloc.add(BugChanged(userDevice: v)),
            ),
          ],
        );
      },
    );
  }
}
