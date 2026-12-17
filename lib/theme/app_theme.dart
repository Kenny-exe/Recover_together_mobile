import 'package:flutter/material.dart';

import '../api/dto.dart';

/// Semantic color tokens shared across light and dark themes.
///
/// The visual language is "Calm Sanctuary": warm stone/pine neutrals, deep
/// restorative sage-teal primary accents, warm amber for milestones, and
/// empathetic (never harsh neon) semantic tones for check-in states.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surfaceCard,
    required this.surfaceSubtle,
    required this.border,
    required this.heroStart,
    required this.heroEnd,
    required this.heroOnPrimary,
    required this.streakAccent,
    required this.streakSurface,
    required this.sosAccent,
    required this.sosSurface,
    required this.successAccent,
    required this.successSurface,
    required this.warningAccent,
    required this.warningSurface,
    required this.urgeAccent,
    required this.urgeSurface,
    required this.supportAccent,
    required this.supportSurface,
    required this.relapseAccent,
    required this.relapseSurface,
    required this.textSecondary,
    required this.chatMineStart,
    required this.chatMineEnd,
    required this.chatTheirs,
  });

  final Color canvas;
  final Color surfaceCard;
  final Color surfaceSubtle;
  final Color border;
  final Color heroStart;
  final Color heroEnd;
  final Color heroOnPrimary;
  final Color streakAccent;
  final Color streakSurface;
  final Color sosAccent;
  final Color sosSurface;
  final Color successAccent;
  final Color successSurface;
  final Color warningAccent;
  final Color warningSurface;
  final Color urgeAccent;
  final Color urgeSurface;
  final Color supportAccent;
  final Color supportSurface;
  final Color relapseAccent;
  final Color relapseSurface;
  final Color textSecondary;
  final Color chatMineStart;
  final Color chatMineEnd;
  final Color chatTheirs;

  static const light = AppColors(
    canvas: Color(0xFFF5F7F5),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEDF2EF),
    border: Color(0xFFE1E8E4),
    heroStart: Color(0xFF0E5E54),
    heroEnd: Color(0xFF1A8273),
    heroOnPrimary: Color(0xFFFFFFFF),
    streakAccent: Color(0xFFD9822B),
    streakSurface: Color(0xFFFDF2E4),
    sosAccent: Color(0xFFC63A46),
    sosSurface: Color(0xFFFCEAED),
    successAccent: Color(0xFF1A7F55),
    successSurface: Color(0xFFE6F5EE),
    warningAccent: Color(0xFFC07616),
    warningSurface: Color(0xFFFDF3E3),
    urgeAccent: Color(0xFFCF5428),
    urgeSurface: Color(0xFFFDECE5),
    supportAccent: Color(0xFF2B63AE),
    supportSurface: Color(0xFFE8F0FB),
    relapseAccent: Color(0xFFB93B49),
    relapseSurface: Color(0xFFFCEAED),
    textSecondary: Color(0xFF566660),
    chatMineStart: Color(0xFF0F6B5F),
    chatMineEnd: Color(0xFF188273),
    chatTheirs: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    canvas: Color(0xFF0D1413),
    surfaceCard: Color(0xFF15201E),
    surfaceSubtle: Color(0xFF1D2C29),
    border: Color(0xFF263834),
    heroStart: Color(0xFF0F4C44),
    heroEnd: Color(0xFF196E61),
    heroOnPrimary: Color(0xFFF2FAF8),
    streakAccent: Color(0xFFF0A955),
    streakSurface: Color(0xFF332615),
    sosAccent: Color(0xFFE86B76),
    sosSurface: Color(0xFF381A1F),
    successAccent: Color(0xFF4CC68E),
    successSurface: Color(0xFF153226),
    warningAccent: Color(0xFFF0AD52),
    warningSurface: Color(0xFF332716),
    urgeAccent: Color(0xFFF2855C),
    urgeSurface: Color(0xFF382018),
    supportAccent: Color(0xFF6BA4F0),
    supportSurface: Color(0xFF17273C),
    relapseAccent: Color(0xFFEA7480),
    relapseSurface: Color(0xFF381A1F),
    textSecondary: Color(0xFF9DB0AA),
    chatMineStart: Color(0xFF146B5F),
    chatMineEnd: Color(0xFF1B8173),
    chatTheirs: Color(0xFF1B2926),
  );

  (Color accent, Color surface) colorsForStatus(CheckInStatus status) =>
      switch (status) {
        CheckInStatus.success => (successAccent, successSurface),
        CheckInStatus.relapse => (relapseAccent, relapseSurface),
        CheckInStatus.struggling => (warningAccent, warningSurface),
        CheckInStatus.strongUrge => (urgeAccent, urgeSurface),
        CheckInStatus.needSupport => (supportAccent, supportSurface),
      };

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surfaceCard,
    Color? surfaceSubtle,
    Color? border,
    Color? heroStart,
    Color? heroEnd,
    Color? heroOnPrimary,
    Color? streakAccent,
    Color? streakSurface,
    Color? sosAccent,
    Color? sosSurface,
    Color? successAccent,
    Color? successSurface,
    Color? warningAccent,
    Color? warningSurface,
    Color? urgeAccent,
    Color? urgeSurface,
    Color? supportAccent,
    Color? supportSurface,
    Color? relapseAccent,
    Color? relapseSurface,
    Color? textSecondary,
    Color? chatMineStart,
    Color? chatMineEnd,
    Color? chatTheirs,
  }) =>
      AppColors(
        canvas: canvas ?? this.canvas,
        surfaceCard: surfaceCard ?? this.surfaceCard,
        surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
        border: border ?? this.border,
        heroStart: heroStart ?? this.heroStart,
        heroEnd: heroEnd ?? this.heroEnd,
        heroOnPrimary: heroOnPrimary ?? this.heroOnPrimary,
        streakAccent: streakAccent ?? this.streakAccent,
        streakSurface: streakSurface ?? this.streakSurface,
        sosAccent: sosAccent ?? this.sosAccent,
        sosSurface: sosSurface ?? this.sosSurface,
        successAccent: successAccent ?? this.successAccent,
        successSurface: successSurface ?? this.successSurface,
        warningAccent: warningAccent ?? this.warningAccent,
        warningSurface: warningSurface ?? this.warningSurface,
        urgeAccent: urgeAccent ?? this.urgeAccent,
        urgeSurface: urgeSurface ?? this.urgeSurface,
        supportAccent: supportAccent ?? this.supportAccent,
        supportSurface: supportSurface ?? this.supportSurface,
        relapseAccent: relapseAccent ?? this.relapseAccent,
        relapseSurface: relapseSurface ?? this.relapseSurface,
        textSecondary: textSecondary ?? this.textSecondary,
        chatMineStart: chatMineStart ?? this.chatMineStart,
        chatMineEnd: chatMineEnd ?? this.chatMineEnd,
        chatTheirs: chatTheirs ?? this.chatTheirs,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroOnPrimary: Color.lerp(heroOnPrimary, other.heroOnPrimary, t)!,
      streakAccent: Color.lerp(streakAccent, other.streakAccent, t)!,
      streakSurface: Color.lerp(streakSurface, other.streakSurface, t)!,
      sosAccent: Color.lerp(sosAccent, other.sosAccent, t)!,
      sosSurface: Color.lerp(sosSurface, other.sosSurface, t)!,
      successAccent: Color.lerp(successAccent, other.successAccent, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warningAccent: Color.lerp(warningAccent, other.warningAccent, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      urgeAccent: Color.lerp(urgeAccent, other.urgeAccent, t)!,
      urgeSurface: Color.lerp(urgeSurface, other.urgeSurface, t)!,
      supportAccent: Color.lerp(supportAccent, other.supportAccent, t)!,
      supportSurface: Color.lerp(supportSurface, other.supportSurface, t)!,
      relapseAccent: Color.lerp(relapseAccent, other.relapseAccent, t)!,
      relapseSurface: Color.lerp(relapseSurface, other.relapseSurface, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      chatMineStart: Color.lerp(chatMineStart, other.chatMineStart, t)!,
      chatMineEnd: Color.lerp(chatMineEnd, other.chatMineEnd, t)!,
      chatTheirs: Color.lerp(chatTheirs, other.chatTheirs, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppColors.dark
          : AppColors.light);
}

class AppTheme {
  static const _seed = Color(0xFF0F6B5F);

  static ThemeData get light => _build(Brightness.light, AppColors.light);
  static ThemeData get dark => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
      primary: isDark ? const Color(0xFF4EC4B0) : const Color(0xFF0F6B5F),
      onPrimary: isDark ? const Color(0xFF072520) : const Color(0xFFFFFFFF),
      primaryContainer:
          isDark ? const Color(0xFF143C35) : const Color(0xFFD9F0EB),
      onPrimaryContainer:
          isDark ? const Color(0xFFC4EFE7) : const Color(0xFF0A433B),
      secondary: isDark ? const Color(0xFFF0A955) : const Color(0xFFC47A24),
      secondaryContainer:
          isDark ? const Color(0xFF3A2A15) : const Color(0xFFFDF0DF),
      error: isDark ? const Color(0xFFEF7A85) : const Color(0xFFC63A46),
      errorContainer:
          isDark ? const Color(0xFF421A20) : const Color(0xFFFCEAED),
      surface: colors.canvas,
      surfaceContainerLowest: colors.surfaceCard,
      surfaceContainerLow: colors.surfaceCard,
      surfaceContainer: colors.surfaceSubtle,
      surfaceContainerHigh: colors.surfaceSubtle,
      surfaceContainerHighest: colors.surfaceSubtle,
      outline: colors.border,
      outlineVariant: colors.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.canvas,
      extensions: [colors],
    );

    final textTheme = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        height: 1.4,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        color: colors.textSecondary,
        height: 1.4,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.border),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF101917) : const Color(0xFFF8FAF9),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
        labelStyle: TextStyle(color: colors.textSecondary),
        hintStyle: TextStyle(color: colors.textSecondary.withValues(alpha: 0.7)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: colors.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: colors.surfaceSubtle,
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
