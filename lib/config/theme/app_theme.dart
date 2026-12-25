import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/config/theme/app_space.dart';
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/widgets/line/line_shapes.dart';

extension AppThemeChoiceX on AppThemeChoice {
  ThemeMode get mode => switch (this) {
    AppThemeChoice.automatic => ThemeMode.system,
    AppThemeChoice.dark => ThemeMode.dark,
    AppThemeChoice.light || AppThemeChoice.sepia => ThemeMode.light,
  };

  ThemeData get light => furqanTheme(
    this == AppThemeChoice.sepia ? FurqanColors.sepia : FurqanColors.light,
  );

  AppLook look(Brightness platform) => switch (this) {
    AppThemeChoice.automatic =>
      platform == Brightness.dark ? AppLook.dark : AppLook.light,
    AppThemeChoice.light => AppLook.light,
    AppThemeChoice.dark => AppLook.dark,
    AppThemeChoice.sepia => AppLook.sepia,
  };
}

ColorScheme furqanScheme(FurqanColors c) => ColorScheme(
  brightness: c.isDark ? Brightness.dark : Brightness.light,
  primary: c.solid,
  onPrimary: c.onSolid,
  primaryContainer: c.wash,
  onPrimaryContainer: c.onWash,
  secondary: c.ink2,
  onSecondary: c.page,
  secondaryContainer: c.sunken,
  onSecondaryContainer: c.ink,
  tertiary: c.now,
  onTertiary: c.page,
  tertiaryContainer: c.nowSoft,
  onTertiaryContainer: c.ink,
  error: c.bad,
  onError: c.onBad,
  errorContainer: c.badSoft,
  onErrorContainer: c.ink,
  surface: c.page,
  onSurface: c.ink,
  onSurfaceVariant: c.ink2,
  surfaceContainerLowest: c.raised,
  surfaceContainerLow: c.sunken,
  surfaceContainer: c.sunken,
  surfaceContainerHigh: c.raised,
  surfaceContainerHighest: c.wash,
  outline: c.lineStrong,
  outlineVariant: c.line,
  inverseSurface: c.solid,
  onInverseSurface: c.onSolid,
  inversePrimary: c.wash,
  scrim: c.scrim,
  shadow: c.scrim,
  surfaceTint: Colors.transparent,
);

SystemUiOverlayStyle systemBars(FurqanColors c) => SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  statusBarBrightness: c.isDark ? Brightness.dark : Brightness.light,
  statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
  systemNavigationBarIconBrightness: c.isDark
      ? Brightness.light
      : Brightness.dark,
);

final _themes = <AppLook, ThemeData>{};

ThemeData furqanTheme(FurqanColors c) =>
    _themes[c.look] ??= _buildTheme(c, furqanScheme(c));

ThemeData _buildTheme(FurqanColors c, ColorScheme scheme) {
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.r3)),
  );
  final focusSide = WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused)
        ? BorderSide(color: c.focus, width: 3)
        : null,
  );
  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 22, vertical: 8),
    ),
    shape: const WidgetStatePropertyAll(buttonShape),
    textStyle: const WidgetStatePropertyAll(AppType.label),
    elevation: const WidgetStatePropertyAll(0),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    side: focusSide,
  );
  Color whenOn(Set<WidgetState> states, Color on, Color off) =>
      states.contains(WidgetState.selected) ? on : off;
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(AppRadius.r3)),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppType.interface,
    scaffoldBackgroundColor: c.page,
    canvasColor: c.page,
    disabledColor: c.ink3,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.wash,
    hoverColor: c.sunken,
    focusColor: c.wash,
    textTheme: const TextTheme(
      displayLarge: AppType.name,
      displaySmall: AppType.display,
      headlineMedium: AppType.number,
      headlineSmall: AppType.title,
      titleLarge: AppType.screenTitle,
      titleMedium: AppType.heading,
      bodyLarge: AppType.row,
      bodyMedium: AppType.body,
      bodySmall: AppType.caption,
      labelLarge: AppType.label,
      labelSmall: AppType.tab,
    ).apply(bodyColor: c.ink, displayColor: c.ink),
    extensions: [c],
    iconTheme: IconThemeData(color: c.ink, size: 24),
    filledButtonTheme: FilledButtonThemeData(
      style: button.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.wash : c.solid,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.onSolid,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.ink,
        ),
        side: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.focused)
              ? BorderSide(color: c.focus, width: 3)
              : BorderSide(color: c.lineStrong, width: 1.5),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button.copyWith(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.ink,
        ),
        textStyle: WidgetStatePropertyAll(underlined(AppType.label, c)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.square(48)),
        iconSize: const WidgetStatePropertyAll(24),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.ink,
        ),
        overlayColor: WidgetStatePropertyAll(c.wash),
        side: focusSide,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      indicator: LineTabIndicator(color: c.solid),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: c.line,
      dividerHeight: 2,
      labelColor: c.ink,
      unselectedLabelColor: c.ink2,
      labelStyle: AppType.label,
      unselectedLabelStyle: AppType.label.weight(FontWeight.w600),
      labelPadding: const EdgeInsets.symmetric(horizontal: 11),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.raised,
      modalBarrierColor: c.scrim.withValues(alpha: .52),
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.lineStrong,
      dragHandleSize: const Size(36, 4),
      elevation: 0,
      modalElevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r4)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.raised,
      barrierColor: c.scrim.withValues(alpha: .52),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(26),
      titleTextStyle: AppType.screenTitle.copyWith(color: c.ink),
      contentTextStyle: AppType.body.copyWith(color: c.ink2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.r4)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.solid,
      actionTextColor: c.onSolid,
      disabledActionTextColor: c.onSolid,
      contentTextStyle: AppType.caption.copyWith(
        color: c.onSolid,
        fontSize: 15,
      ),
      insetPadding: const EdgeInsets.all(12),
      elevation: 0,
      shape: buttonShape,
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => whenOn(
          s,
          s.contains(WidgetState.disabled) ? c.ink3 : c.solid,
          Colors.transparent,
        ),
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => whenOn(
          s,
          s.contains(WidgetState.disabled) ? c.page : c.onSolid,
          c.lineStrong,
        ),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => whenOn(s, Colors.transparent, c.lineStrong),
      ),
      trackOutlineWidth: const WidgetStatePropertyAll(2),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      trackShape: const LineTrackShape(),
      thumbShape: RingThumbShape(fill: c.raised),
      overlayShape: SliderComponentShape.noOverlay,
      activeTrackColor: c.solid,
      inactiveTrackColor: c.lineStrong,
      disabledActiveTrackColor: c.ink3,
      disabledInactiveTrackColor: c.line,
      thumbColor: c.solid,
      disabledThumbColor: c.ink3,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      showValueIndicator: ShowValueIndicator.never,
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => whenOn(s, c.solid, c.lineStrong),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      minTileHeight: 64,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      titleTextStyle: AppType.row.copyWith(color: c.ink),
      subtitleTextStyle: AppType.caption.copyWith(color: c.ink2),
      iconColor: c.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.focused) ? c.raised : c.sunken,
      ),
      hintStyle: AppType.body.copyWith(color: c.ink3),
      prefixIconColor: c.ink,
      suffixIconColor: c.ink,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: field(c.lineStrong, 1.5),
      disabledBorder: field(c.line, 1.5),
      focusedBorder: field(c.ink, 2),
      errorBorder: field(c.bad, 1.5),
      focusedErrorBorder: field(c.bad, 2),
      border: field(c.lineStrong, 1.5),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.now,
      selectionColor: c.nowSoft,
      selectionHandleColor: c.ink,
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: AppType.caption.copyWith(color: c.onSolid),
      decoration: BoxDecoration(
        color: c.solid,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.r2)),
      ),
    ),
  );
}

TextStyle underlined(TextStyle style, FurqanColors c, [Color? color]) =>
    style.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: color ?? c.lineStrong,
      decorationThickness: 1.5,
    );
