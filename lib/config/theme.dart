import 'package:material_ui/material_ui.dart';

/// Every color, radius and gap of the app is here.
class AppColors {
  static const primary = Color(0xFF1E4E8C);
  static const primarySoft = Color(0xFFD6E2FB);
  static const success = Color(0xFF0B7044);
  static const successSoft = Color(0xFFE1F5E8);
  static const danger = Color(0xFF9B1C1C);
  static const dangerStrong = Color(0xFFC93636);
  static const dangerSoft = Color(0xFFFCE9E9);
  static const neutralSoft = Color(0xFFECEFF7);
  static const background = Color(0xFFF5F7FB);
  static const card = Colors.white;
  static const border = Color(0xFFDCE1EB);
  static const text = Color(0xFF1A1D24);
  static const textSoft = Color(0xFF5B6475);
}

class AppSizes {
  static const double radius = 12;
  static const double gap = 12;
  static const double page = 16;
  static const double tap = 50;
}

ThemeData buildTheme() {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        borderSide: BorderSide(color: color, width: width),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius));

  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      error: AppColors.danger,
      surface: AppColors.card,
      onSurface: AppColors.text,
    ),
    scaffoldBackgroundColor: AppColors.background,
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 20, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      hintStyle: const TextStyle(color: AppColors.textSoft, fontWeight: FontWeight.w400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      errorMaxLines: 3,
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.primary, 1.6),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, AppSizes.tap),
        shape: shape,
        textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, AppSizes.tap),
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.border),
        shape: shape,
        textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.primarySoft,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: shape),
  );
}
