import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/models.dart';

/// Category as a grid of icon tiles.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final BugCategory selected;
  final ValueChanged<BugCategory> onSelected;

  static IconData _icon(BugCategory category) => switch (category) {
    BugCategory.crash => Icons.bolt_rounded,
    BugCategory.functional => Icons.block_rounded,
    BugCategory.visual => Icons.brush_rounded,
    BugCategory.performance => Icons.hourglass_bottom_rounded,
    BugCategory.other => Icons.more_horiz_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return _Section(
      label: 'Category',
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 10.0;
          final width = (constraints.maxWidth - gap * 2) / 3;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final category in BugCategory.values)
                SizedBox(
                  width: width,
                  child: _Option(
                    label: category.label,
                    selected: category == selected,
                    color: accent,
                    onTap: () => onSelected(category),
                    leading: Icon(_icon(category), size: 26),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Severity as a colour scale from calm to urgent.
class SeverityPicker extends StatelessWidget {
  const SeverityPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final BugSeverity selected;
  final ValueChanged<BugSeverity> onSelected;

  static Color _color(BugSeverity severity) => switch (severity) {
    BugSeverity.low => Brand.mint,
    BugSeverity.medium => const Color(0xFFD98E04),
    BugSeverity.high => Brand.tangerine,
    BugSeverity.critical => const Color(0xFFD92D4B),
  };

  @override
  Widget build(BuildContext context) {
    return _Section(
      label: 'Severity',
      child: Row(
        children: [
          for (final severity in BugSeverity.values) ...[
            if (severity.index > 0) const SizedBox(width: 8),
            Expanded(
              child: _Option(
                label: severity.label,
                selected: severity == selected,
                color: _color(severity),
                onTap: () => onSelected(severity),
                leading: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _color(severity),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.color,
    required this.leading,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppTheme.radius);
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.13)
              : scheme.surfaceContainerLow,
          borderRadius: radius,
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: Column(
                children: [
                  IconTheme(
                    data: IconThemeData(
                      color: selected ? color : scheme.onSurfaceVariant,
                    ),
                    child: leading,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
