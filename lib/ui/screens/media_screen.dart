import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../app/transitions.dart';
import '../../blocs/feedback_form/feedback_form_bloc.dart';
import '../../data/models.dart';
import '../../services/media_picker_service.dart';
import '../widgets/flow_scaffold.dart';
import 'thank_you_screen.dart';

/// Screen 4: attach screenshots, images or videos, then submit.
class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key, required this.ownerId});

  final String ownerId;

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  @override
  void initState() {
    super.initState();
    context.read<FeedbackFormBloc>().add(const LostMediaRecoveryRequested());
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<FeedbackFormBloc, FeedbackFormState>(
          listenWhen: (p, c) => p.noticeCount != c.noticeCount,
          listener: (context, state) => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.notice!))),
        ),
        BlocListener<FeedbackFormBloc, FeedbackFormState>(
          listenWhen: (p, c) =>
              p.status != c.status && c.status == SubmissionStatus.success,
          listener: (context, state) => Navigator.of(context)
              .pushAndRemoveUntil(
                slideFadeRoute<void>(const ThankYouScreen()),
                (route) => route.isFirst,
              ),
        ),
      ],
      child: BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
        builder: (context, state) {
          final bloc = context.read<FeedbackFormBloc>();
          final submitting = state.status != SubmissionStatus.editing;
          final count = state.attachments.length;
          return PopScope(
            canPop: !submitting,
            child: FlowScaffold(
              step: FlowStep.proof,
              title: 'Show us',
              subtitle:
                  'Optional. Up to ${FeedbackFormBloc.maxAttachments} files, 50 MB each.',
              actionLabel: 'Submit feedback',
              busy: submitting || state.picking,
              onAction: () => bloc.add(FeedbackSubmitted(widget.ownerId)),
              children: [
                Row(
                  children: [
                    for (final (source, icon, label, colors) in const [
                      (
                        MediaSource.gallery,
                        Icons.photo_library_rounded,
                        'Gallery',
                        Brand.aboutYou,
                      ),
                      (
                        MediaSource.cameraPhoto,
                        Icons.photo_camera_rounded,
                        'Photo',
                        Brand.issue,
                      ),
                      (
                        MediaSource.cameraVideo,
                        Icons.videocam_rounded,
                        'Video',
                        Brand.proof,
                      ),
                    ])
                      Expanded(
                        child: _SourceButton(
                          icon: icon,
                          label: label,
                          colors: colors,
                          onTap: submitting
                              ? null
                              : () => bloc.add(MediaPickRequested(source)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: count == 0
                      ? const _EmptyMedia()
                      : GridView.count(
                          key: ValueKey(count),
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          shrinkWrap: true,
                          // Otherwise it inherits the status bar inset.
                          padding: EdgeInsets.zero,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            for (final attachment in state.attachments)
                              _Thumbnail(
                                attachment: attachment,
                                onRemove: submitting
                                    ? null
                                    : () => bloc.add(
                                        AttachmentRemoved(attachment),
                                      ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: Brand.gradient(colors),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: colors.first.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyMedia extends StatelessWidget {
  const _EmptyMedia();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _DashedBorder(scheme.primary.withValues(alpha: 0.45)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(
          children: [
            Icon(
              Icons.add_photo_alternate_rounded,
              size: 44,
              color: scheme.primary,
            ),
            const SizedBox(height: 10),
            Text(
              'Nothing attached yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'A screenshot says a thousand words.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 14) {
        canvas.drawPath(metric.extractPath(at, at + 7), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.attachment, required this.onRemove});

  final DraftAttachment attachment;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Icon(
        attachment.isVideo
            ? Icons.play_circle_outline
            : Icons.broken_image_outlined,
        size: 36,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          attachment.isVideo
              ? placeholder
              : Image.file(
                  File(attachment.path),
                  fit: BoxFit.cover,
                  cacheWidth: 360, // Decode small: originals can be huge.
                  semanticLabel: 'Attached image',
                  errorBuilder: (_, _, _) => placeholder,
                ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton.filledTonal(
              tooltip: 'Remove attachment',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
