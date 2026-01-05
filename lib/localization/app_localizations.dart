import 'package:flutter/material.dart';
import 'language_service.dart';

/// Easy access to translations
class AppLocalizations {
  final BuildContext context;
  
  AppLocalizations(this.context);
  
  static LanguageService get _service => LanguageService.instance;
  
  /// Shortcut for translation
  static String t(String key) {
    return _service.translate(key);
  }
  
  /// Translation with parameters
  static String tp(String key, {Map<String, dynamic>? params}) {
    return _service.translate(key, params: params);
  }
  
  /// Format currency
  static String c(double amount, {bool compact = false}) {
    return _service.formatCurrency(amount, compact: compact);
  }
  
  /// Format date
  static String d(DateTime date, {String? format}) {
    return _service.formatDate(date, format: format);
  }
  
  /// Format number
  static String n(num value, {int? decimalDigits}) {
    return _service.formatNumber(value, decimalDigits: decimalDigits);
  }
  
  /// Format percentage
  static String p(double value) {
    return _service.formatPercentage(value);
  }
  
  /// Current locale
  static Locale get locale => _service.locale;
  
  /// Current locale string (e.g., "hi_IN")
  static String get currentLocale => _service.currentLocale;
  
  /// Is Hindi
  static bool get isHindi => _service.isHindi;
  
  /// Language name
  static String get languageName => _service.currentLanguageName;
  
  /// Toggle language
  static Future<void> toggle() async {
    await _service.toggleLanguage();
  }
  
  /// Set language by code
  static Future<void> setLanguage(String code) async {
    await _service.setLanguageByCode(code);
  }
  
  /// Get language flag
  static String get flag => _service.getLanguageFlag();
  
  /// Get locale info
  static Map<String, String> get localeInfo => _service.localeInfo;
}

/// Extension for BuildContext
extension LocalizationExtension on BuildContext {
  /// Translation
  String tr(String key) {
    return AppLocalizations.t(key);
  }
  
  /// Translation with parameters
  String trp(String key, {Map<String, dynamic>? params}) {
    return AppLocalizations.tp(key, params: params);
  }
  
  /// Format currency
  String fc(double amount, {bool compact = false}) {
    return AppLocalizations.c(amount, compact: compact);
  }
  
  /// Format date
  String fd(DateTime date, {String? format}) {
    return AppLocalizations.d(date, format: format);
  }
  
  /// Format number
  String fn(num value, {int? decimalDigits}) {
    return AppLocalizations.n(value, decimalDigits: decimalDigits);
  }
  
  /// Format percentage
  String fp(double value) {
    return AppLocalizations.p(value);
  }
  
  /// Toggle language
  Future<void> toggleLang() async {
    await AppLocalizations.toggle();
  }
  
  /// Set language
  Future<void> setLang(String code) async {
    await AppLocalizations.setLanguage(code);
  }
  
  /// Current locale
  String get currentLocale => AppLocalizations.currentLocale;
  
  /// Is Hindi
  bool get isHindi => AppLocalizations.isHindi;
  
  /// Language name
  String get languageName => AppLocalizations.languageName;
  
  /// Language flag
  String get languageFlag => AppLocalizations.flag;
  
  /// Locale info
  Map<String, String> get localeInfo => AppLocalizations.localeInfo;
}