import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/transitions.dart';
import '../../blocs/feedback_form/feedback_form_bloc.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../widgets/flow_scaffold.dart';
import '../widgets/labeled_field.dart';
import '../widgets/owner_sheet.dart';
import 'bug_description_screen.dart';

/// Screen 2: who is giving feedback. Also the root of the collection loop.
class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (previous, current) =>
          previous.continueCount != current.continueCount &&
          current.completedStep == FormStep.userDetails,
      listener: (context, state) => Navigator.of(context)
          .push(slideFadeRoute<void>(BugDescriptionScreen(ownerId: owner.uid))),
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final show = state.showErrors(FormStep.userDetails);
        final submitter = state.submitter;
        return FlowScaffold(
          // A new draft rebuilds the fields empty.
          key: ValueKey(state.draftId),
          step: FlowStep.you,
          title: 'About you',
          subtitle: 'So we can follow up on your feedback.',
          appBarActions: [
            IconButton(
              tooltip: 'Owner options',
              icon: const Icon(Icons.shield_moon_rounded),
              onPressed: () => showOwnerSheet(context, owner),
            ),
          ],
          actionLabel: 'Continue',
          onAction: () =>
              bloc.add(const StepContinueRequested(FormStep.userDetails)),
          children: [
            LabeledField(
              label: 'Full name',
              icon: Icons.person_outline,
              initialValue: submitter.name,
              capitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              maxLength: Validators.maxName,
              errorText: show ? Validators.name(submitter.name) : null,
              onChanged: (v) => bloc.add(SubmitterChanged(name: v)),
            ),
            LabeledField(
              label: 'Email',
              icon: Icons.mail_outline,
              initialValue: submitter.email,
              keyboardType: TextInputType.emailAddress,
              maxLength: Validators.maxEmail,
              errorText: show ? Validators.email(submitter.email) : null,
              onChanged: (v) => bloc.add(SubmitterChanged(email: v)),
            ),
            LabeledField(
              label: 'Contact number',
              icon: Icons.phone_outlined,
              initialValue: submitter.contact,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              maxLength: Validators.maxContact,
              errorText: show ? Validators.contact(submitter.contact) : null,
              onChanged: (v) => bloc.add(SubmitterChanged(contact: v)),
            ),
          ],
        );
      },
    );
  }
}
