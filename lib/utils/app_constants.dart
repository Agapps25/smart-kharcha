import 'package:flutter/material.dart';

class AppConstants {
  // -------- SPLASH SCREEN SPECIFIC --------
  static const Duration splashDuration = Duration(seconds: 2);
  static const String appIconPath = 'assets/icons/app_icon.png';
  static const Color splashBackgroundColor = Color(0xFF2563EB); // Same as primaryColor
  
  // Language keys for splash screen
  static const String appTitleKey = 'app_title';
  static const String appTaglineKey = 'app_tagline';
  static const String loadingKey = 'loading';
  
  // Responsive sizes for splash screen
  static double getSplashIconSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width * 0.3; // 30% of screen width
  }
  
  static double getSplashContainerSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width * 0.4; // 40% of screen width
  }

  // -------- SPACING --------
  static const double paddingXS = 4;
  static const double paddingS = 8;
  static const double paddingM = 16;
  static const double paddingL = 24;
  static const double paddingXL = 32;

  // -------- RADIUS --------
  static const double radiusXS = 4;
  static const double radiusS = 8;
  static const double radiusM = 12;
  static const double radiusL = 16;
  static const double radiusXL = 20;
  static const double radiusXXL = 28;

  // -------- ANIMATION --------
  static const Duration shortAnim = Duration(milliseconds: 200);
  static const Duration mediumAnim = Duration(milliseconds: 300);
  static const Duration longAnim = Duration(milliseconds: 500);

  // -------- COLORS --------
  static const Color primaryColor = Color(0xFF2563EB);
  static const Color secondaryColor = Color(0xFF10B981);
  static const Color accentColor = Color(0xFFF59E0B);
  
  static const Color incomeColor = Color(0xFF00B894);
  static const Color expenseColor = Color(0xFFD63031);
  
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color errorColor = Color(0xFFEF4444);
  static const Color infoColor = Color(0xFF3B82F6);
  
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textDisabled = Color(0xFF9CA3AF);
  
  static const Color backgroundLight = Color(0xFFF9FAFB);
  static const Color backgroundDark = Color(0xFF111827);
  
  static const Color shimmerBaseLight = Color(0xFFE5E7EB);
  static const Color shimmerHighlightLight = Color(0xFFF3F4F6);
  static const Color shimmerBaseDark = Color(0xFF374151);
  static const Color shimmerHighlightDark = Color(0xFF4B5563);

  // -------- LIST --------
  static const int shimmerItemCount = 6;
  static const int defaultPageSize = 20;
  static const int maxCategoryDisplay = 6;
  static const int maxTransactionsExport = 500;
  static const int maxTransactionsDisplay = 100;

  // -------- TEXTS --------
  static const double fontSizeXS = 10;
  static const double fontSizeS = 12;
  static const double fontSizeM = 14;
  static const double fontSizeL = 16;
  static const double fontSizeXL = 18;
  static const double fontSizeXXL = 22;
  static const double fontSizeXXXL = 28;

  // -------- ICONS --------
  static const double iconSizeXS = 16;
  static const double iconSizeS = 20;
  static const double iconSizeM = 24;
  static const double iconSizeL = 28;
  static const double iconSizeXL = 32;

  // -------- OTHERS --------
  static const double defaultBorderWidth = 1;
  static const double defaultElevation = 2;
  static const double fabSize = 56;
  static const double appBarHeight = 56;

  // -------- STRINGS --------
  static const String appName = 'Smart Kharcha';
  static const String appVersion = '1.0.0';
  static const String developerEmail = 'agappsolutions25@gmail.com';
  
  // -------- VALIDATION --------
  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 500;
  static const double maxAmount = 1000000000; // 1 billion
  static const double minAmount = 1;

  // -------- FILES --------
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10MB
  static const int maxExportFileSizeBytes = 50 * 1024 * 1024; // 50MB

  // -------- ANIMATION CURVES --------
  static const Curve defaultCurve = Curves.easeInOut;
  static const Curve bounceCurve = Curves.bounceOut;
  static const Curve elasticCurve = Curves.elasticOut;

  // -------- LOCALIZATION --------
  static const String defaultLocale = 'en_IN';
  static const List<String> supportedLocales = ['en', 'hi'];
  
  // -------- STORAGE --------
  static const String transactionsBoxName = 'transactions_box';
  static const String settingsBoxName = 'settings_box';
  static const String backupBoxName = 'backup_box';
  
  // -------- KEYS --------
  static const String hasSeenOnboardingKey = 'hasSeenOnboarding';
  static const String appLanguageKey = 'appLanguage';
  static const String themeModeKey = 'themeMode';
  
  // -------- URLs --------
  static const String privacyPolicyUrl = 'https://example.com/privacy';
  static const String termsOfServiceUrl = 'https://example.com/terms';
  static const String supportEmail = 'support@example.com';
  
  // -------- MISC --------
  static const int debounceMilliseconds = 300;
  static const int autoSaveDelaySeconds = 2;
  static const int snackBarDurationSeconds = 4;
  static const int undoDurationSeconds = 5;
}