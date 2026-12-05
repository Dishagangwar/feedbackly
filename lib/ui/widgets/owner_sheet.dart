import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/owner/owner_bloc.dart';
import '../../core/locator.dart';
import '../../data/models.dart';
import 'gradient_button.dart';

Future<void> showOwnerSheet(BuildContext context, DeviceOwner owner) {
  final authBloc = context.read<AuthBloc>();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider(
      create: (_) => OwnerBloc(
        owner: owner,
        database: locator(),
        biometrics: locator(),
        exporter: locator(),
      )..add(const OwnerPanelOpened()),
      child: BlocListener<OwnerBloc, OwnerState>(
        listenWhen: (p, c) => c.status == OwnerStatus.signOutApproved,
        listener: (_, _) => authBloc.add(const AuthSignOutRequested()),
        child: OwnerPanel(owner: owner),
      ),
    ),
  );
}

/// Export and sign-out. Feedback contents are never shown on screen, because
/// the device may be in a submitter's hands.
class OwnerPanel extends StatelessWidget {
  const OwnerPanel({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: BlocBuilder<OwnerBloc, OwnerState>(
          builder: (context, state) {
            final bloc = context.read<OwnerBloc>();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SummaryCard(owner: owner, count: state.count),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: _StatusMessage(state),
                ),
                const SizedBox(height: 18),
                GradientButton(
                  label: 'Export CSV',
                  icon: Icons.fingerprint,
                  colors: Brand.aboutYou,
                  busy: state.status == OwnerStatus.exporting,
                  onPressed: state.busy || (state.count ?? 0) == 0
                      ? null
                      : () => bloc.add(const ExportRequested()),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const OwnerSignOutRequested()),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.owner, required this.count});

  final DeviceOwner owner;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.8);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: Brand.gradient(const [Brand.night, Brand.violet]),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                foregroundColor: Brand.violet,
                child: Text(
                  owner.name.isEmpty
                      ? '?'
                      : owner.name.characters.first.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      owner.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: soft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.verified_user_rounded, color: soft),
            ],
          ),
          const SizedBox(height: 18),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: count ?? 0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              count == null ? '–' : '$value',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == null
                ? 'Loading…'
                : 'feedback ${count == 1 ? 'entry' : 'entries'} collected',
            style: TextStyle(color: soft),
          ),
        ],
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage(this.state);

  final OwnerState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (text, background, foreground) = switch (state.status) {
      OwnerStatus.exported => (
        'Saved to ${state.message}',
        Brand.mint.withValues(alpha: 0.16),
        scheme.onSurface,
      ),
      OwnerStatus.failed => (
        state.message!,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      _ => (null, null, null),
    };
    if (text == null) return const SizedBox(width: double.infinity);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Text(text, style: TextStyle(color: foreground)),
      ),
    );
  }
}
