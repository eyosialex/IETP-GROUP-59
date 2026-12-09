import 'package:flutter/material.dart';

/// Semantic color tokens extracted from the Smart Facade Figma design system
/// for both Light and Dark themes.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.scaffoldBg,
    required this.surface,
    required this.surfaceElevated,
    required this.navBarBg,
    required this.primary,
    required this.onPrimary,
    required this.brandBadgeBg,
    required this.brandBadgeFg,
    required this.selectedModeBg,
    required this.softMintBg,
    required this.accentGreen,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.cancelFill,
    required this.cancelText,
    required this.destructive,
    required this.destructiveBorder,
    required this.cardShadow,
  });

  final Color scaffoldBg;
  final Color surface;
  final Color surfaceElevated;
  final Color navBarBg;
  final Color primary;
  final Color onPrimary;
  final Color brandBadgeBg;
  final Color brandBadgeFg;
  final Color selectedModeBg;
  final Color softMintBg;
  final Color accentGreen;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color cancelFill;
  final Color cancelText;
  final Color destructive;
  final Color destructiveBorder;
  final Color cardShadow;

  static const light = AppColors(
    scaffoldBg: Color(0xFFF7F8F3),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F4EE),
    navBarBg: Color(0xF2FFFFFF),
    primary: Color(0xFF244C3A),
    onPrimary: Color(0xFFFFFFFF),
    brandBadgeBg: Color(0xFF244C3A),
    brandBadgeFg: Color(0xFFFFFFFF),
    selectedModeBg: Color(0xFFF4F8F3),
    softMintBg: Color(0xFFE5EDE3),
    accentGreen: Color(0xFF64866C),
    textPrimary: Color(0xFF202820),
    textSecondary: Color(0xFF737C73),
    border: Color(0xFFE2E8DF),
    cancelFill: Color(0xFFC8E6C9),
    cancelText: Color(0xFF244C3A),
    destructive: Color(0xFFBA1A1A),
    destructiveBorder: Color(0xFFFFDAD6),
    cardShadow: Color(0x0D202820),
  );

  static const dark = AppColors(
    scaffoldBg: Color(0xFF121412),
    surface: Color(0xFF1E201F),
    surfaceElevated: Color(0xFF292A29),
    navBarBg: Color(0xFF1A1C1B),
    primary: Color(0xFFB0CEBA),
    onPrimary: Color(0xFF121412),
    brandBadgeBg: Color(0xFF274133),
    brandBadgeFg: Color(0xFFB0CEBA),
    selectedModeBg: Color(0xFF1C3628),
    softMintBg: Color(0xFF274133),
    accentGreen: Color(0xFFB0CEBA),
    textPrimary: Color(0xFFE3E2E0),
    textSecondary: Color(0xFFC2C8C2),
    border: Color(0x66424844),
    cancelFill: Color(0xFF424844),
    cancelText: Color(0xFFE3E2E0),
    destructive: Color(0xFFFFB4AB),
    destructiveBorder: Color(0xFF5C2B29),
    cardShadow: Color(0x33000000),
  );

  @override
  AppColors copyWith({
    Color? scaffoldBg,
    Color? surface,
    Color? surfaceElevated,
    Color? navBarBg,
    Color? primary,
    Color? onPrimary,
    Color? brandBadgeBg,
    Color? brandBadgeFg,
    Color? selectedModeBg,
    Color? softMintBg,
    Color? accentGreen,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? cancelFill,
    Color? cancelText,
    Color? destructive,
    Color? destructiveBorder,
    Color? cardShadow,
  }) {
    return AppColors(
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      navBarBg: navBarBg ?? this.navBarBg,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      brandBadgeBg: brandBadgeBg ?? this.brandBadgeBg,
      brandBadgeFg: brandBadgeFg ?? this.brandBadgeFg,
      selectedModeBg: selectedModeBg ?? this.selectedModeBg,
      softMintBg: softMintBg ?? this.softMintBg,
      accentGreen: accentGreen ?? this.accentGreen,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      cancelFill: cancelFill ?? this.cancelFill,
      cancelText: cancelText ?? this.cancelText,
      destructive: destructive ?? this.destructive,
      destructiveBorder: destructiveBorder ?? this.destructiveBorder,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      brandBadgeBg: Color.lerp(brandBadgeBg, other.brandBadgeBg, t)!,
      brandBadgeFg: Color.lerp(brandBadgeFg, other.brandBadgeFg, t)!,
      selectedModeBg: Color.lerp(selectedModeBg, other.selectedModeBg, t)!,
      softMintBg: Color.lerp(softMintBg, other.softMintBg, t)!,
      accentGreen: Color.lerp(accentGreen, other.accentGreen, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      cancelFill: Color.lerp(cancelFill, other.cancelFill, t)!,
      cancelText: Color.lerp(cancelText, other.cancelText, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      destructiveBorder: Color.lerp(
        destructiveBorder,
        other.destructiveBorder,
        t,
      )!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light => _buildTheme(Brightness.light, AppColors.light);

  static ThemeData get dark => _buildTheme(Brightness.dark, AppColors.dark);

  static ThemeData _buildTheme(Brightness brightness, AppColors colors) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF244C3A),
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        error: colors.destructive,
      ),
      extensions: [colors],
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: colors.textPrimary,
        displayColor: colors.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? colors.surface
            : colors.surfaceElevated,
        hintStyle: TextStyle(color: colors.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.destructive),
        ),
      ),
    );
  }
}
