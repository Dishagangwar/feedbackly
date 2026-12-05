import 'package:flutter/material.dart';

/// Colours and gradients that give the app its identity.
abstract final class Brand {
  static const Color night = Color(0xFF110B2E);
  static const Color violet = Color(0xFF5B3DF5);
  static const Color orchid = Color(0xFF9B4DFF);
  static const Color coral = Color(0xFFE83E6C);
  static const Color tangerine = Color(0xFFF9763C);
  static const Color teal = Color(0xFF067A82);
  static const Color mint = Color(0xFF14A877);
  static const Color amber = Color(0xFFFFB02E);

  static const List<Color> aboutYou = [violet, orchid];
  static const List<Color> issue = [coral, tangerine];
  static const List<Color> proof = [teal, mint];
  static const List<Color> celebrate = [violet, orchid, coral];

  static LinearGradient gradient(List<Color> colors) => LinearGradient(
    colors: colors,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

abstract final class AppTheme {
  static const String font = 'Jakarta';
  static const double radius = 18;
  static const double gutter = 24;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: Brand.violet,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).copyWith(
          surface: dark ? const Color(0xFF100D1F) : Colors.white,
          surfaceContainerLow: dark
              ? const Color(0xFF1C1832)
              : const Color(0xFFF4F2FB),
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    final base = ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: font,
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: inputs(scheme),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
    );
  }

  /// Soft filled fields; the accent outline appears on focus.
  static InputDecorationThemeData inputs(ColorScheme scheme) {
    InsetLabelBorder border(Color color, [double width = 1.8]) =>
        InsetLabelBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(scheme.primary),
      errorBorder: border(scheme.error, 1.2),
      focusedErrorBorder: border(scheme.error),
      floatingLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
  }
}

/// A rounded outline that keeps the floating label inside the filled box,
/// instead of notching it into the top edge.
class InsetLabelBorder extends OutlineInputBorder {
  const InsetLabelBorder({super.borderSide, super.borderRadius});

  @override
  bool get isOutline => false;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);

  // The overrides below keep this type through copies and animations.
  @override
  InsetLabelBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => InsetLabelBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  InsetLabelBorder scale(double t) => InsetLabelBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is InsetLabelBorder ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is InsetLabelBorder ? _lerp(this, b, t) : super.lerpTo(b, t);

  static InsetLabelBorder _lerp(
    InsetLabelBorder a,
    InsetLabelBorder b,
    double t,
  ) => InsetLabelBorder(
    borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
    borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
  );
}
