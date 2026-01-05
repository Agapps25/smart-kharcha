import 'dart:convert';
import 'dart:ui' as ui; // ✅ ADD THIS IMPORT FOR PlatformDispatcher
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import 'utils/formatters.dart';

class LanguageService extends ChangeNotifier {
  // Singleton instance
  static LanguageService? _instance;
  static LanguageService get instance => _instance!;
  
  // Current locale
  Locale _locale = const Locale('en', 'IN');
  Locale get locale => _locale;
  
  // ✅ ADDED: Current locale getter
  String get currentLocale {
    final countryCode = _locale.countryCode ?? 'IN';
    return '${_locale.languageCode}_$countryCode';
  }
  
  // ✅ ADDED: Locale code without country
  String get currentLocaleCode => _locale.languageCode;
  
  // ✅ ADDED: Country code
  String get currentCountryCode => _locale.countryCode ?? 'IN';
  
  // Translation cache
  Map<String, dynamic> _translations = {};
  Map<String, dynamic> _fallbackTranslations = {};
  
  // Language info
  bool get isHindi => _locale.languageCode == 'hi';
  bool get isEnglish => _locale.languageCode == 'en';
  String get currentLanguageName => isHindi ? 'हिंदी' : 'English';
  String get currentLanguageCode => _locale.languageCode;
  
  // ✅ ADDED: Display locale with country
  String get displayLocale {
    if (isHindi) {
      return 'हिंदी (भारत)';
    } else {
      return 'English (India)';
    }
  }
  
  // ✅ ADDED: Locale info as map
  Map<String, String> get localeInfo {
    return {
      'language': _locale.languageCode,
      'country': _locale.countryCode ?? 'IN',
      'locale': currentLocale,
      'name': currentLanguageName,
      'flag': getLanguageFlag(),
    };
  }
  
  // Text direction (both Hindi and English are LTR)
  ui.TextDirection get textDirection => ui.TextDirection.ltr; // ✅ FIXED: Direct constant
  bool get isRTL => false;
  TextAlign get textAlign => TextAlign.left;
  
  // Formatters
  NumberFormat get currencyFormatter => 
      LocaleFormatters.getCurrencyFormatter(_locale.toString());
  DateFormat get dateFormatter => 
      LocaleFormatters.getDateFormatter(_locale.toString());
  
  // Track usage (simple in-memory)
  final Map<String, int> _keyUsage = {};
  final Set<String> _missingKeys = {};
  
  // OLD KEY to NEW KEY MAPPING (for backward compatibility)
  static final Map<String, String> _oldToNewKeyMap = {
    'app_title': 'app.title',
    'balance': 'common.balance',
    'net_balance': 'home.net_balance',
    'income': 'common.income',
    'expense': 'common.expense',
    'new_entry': 'home.new_entry',
    'save': 'common.save',
    'cancel': 'common.cancel',
    'update': 'common.update',
    'edit_entry': 'transactions.edit_entry',
    'undo': 'common.undo',
    'delete': 'common.delete',
    'delete_all': 'settings.delete_all',
    'search_hint': 'transactions.search_hint',
    'no_data': 'home.no_data',
    'delete_msg': 'transactions.delete_msg',
    'no_transactions': 'transactions.no_transactions',
    'today': 'filters.today',
    'weekly': 'filters.weekly',
    'monthly': 'filters.monthly',
    'all': 'filters.all',
    'all_time': 'filters.all_time',
    'amount': 'transactions.amount',
    'title_hint': 'transactions.title_hint',
    'category': 'transactions.category',
    'payment_mode': 'transactions.payment_mode',
    'reports': 'reports.reports',
    'spending_by_category': 'reports.spending_by_category',
    'total_income': 'reports.total_income',
    'total_expense': 'reports.total_expense',
    'category_details': 'reports.category_details',
    'settings': 'settings.settings',
    'general': 'settings.general',
    'language': 'settings.language',
    'export_pdf': 'settings.export_pdf',
    'export_excel': 'settings.export_excel',
    'export_success': 'settings.export_success',
    'support': 'settings.support',
    'contact_us': 'settings.contact_us',
    'privacy_policy': 'settings.privacy_policy',
    'terms_of_service': 'settings.terms_of_service',
    'clear_data': 'settings.clear_data',
    'confirm': 'common.confirm',
    'clear_warning': 'settings.clear_warning',
    'ok': 'common.ok',
    'skip': 'common.skip',
    'next': 'common.next',
    'get_started': 'app.get_started',
    'food': 'categories.food',
    'transport': 'categories.transport',
    'shopping': 'categories.shopping',
    'bills': 'categories.bills',
    'entertainment': 'categories.entertainment',
    'health': 'categories.health',
    'education': 'categories.education',
    'other': 'categories.other',
    'cash': 'payment_modes.cash',
    'card': 'payment_modes.card',
    'upi': 'payment_modes.upi',
    'online': 'payment_modes.online',
    'all_transactions': 'transactions.all_transactions',
    'filter_by': 'filters.filter_by',
    'sort_by': 'filters.sort_by',
    'newest_first': 'filters.newest_first',
    'oldest_first': 'filters.oldest_first',
    'high_to_low': 'filters.high_to_low',
    'low_to_high': 'filters.low_to_high',
    'type_filter': 'filters.type_filter',
    'date': 'transactions.date',
    'select_period': 'filters.select_period',
    'custom_period': 'filters.custom_period',
    'clear_filter': 'filters.clear_filter',
    'add_transaction': 'transactions.add_transaction',
    'edit_transaction': 'transactions.edit_transaction',
    'description': 'transactions.description',
    'enter_amount': 'transactions.enter_amount',
    'amount_required': 'transactions.amount_required',
    'title_required': 'transactions.title_required',
    'welcome': 'app.welcome',
    'recent_transactions': 'home.recent_transactions',
    'view_all': 'home.view_all',
    'add_first_transaction': 'home.add_first_transaction',
    'income_type': 'transactions.income_type',
    'expense_type': 'transactions.expense_type',
    'select_type': 'transactions.select_type',
    'transactions': 'transactions.transactions',
  };
  
  // Initialize singleton
  static Future<LanguageService> init() async {
    if (_instance == null) {
      _instance = LanguageService._internal();
      await _instance!._loadSavedLanguage();
      await _instance!._loadTranslations();
    }
    return _instance!;
  }
  
  LanguageService._internal();
  
  /// Load saved language preference
  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Try to get language in new format
      String? savedLanguage = prefs.getString('app_language');
      
      // If not found in new format, check old format and migrate
      if (savedLanguage == null) {
        final bool? oldValue = prefs.getBool('appLanguage');
        if (oldValue != null) {
          savedLanguage = oldValue ? 'hi' : 'en';
          await prefs.setString('app_language', savedLanguage);
          await prefs.remove('appLanguage');
          debugPrint('✅ Migrated language: $oldValue → $savedLanguage');
        }
      }
      
      _locale = Locale(savedLanguage ?? 'en', 'IN');
      debugPrint('🌍 Language loaded: ${_locale.languageCode}');
    } catch (e) {
      debugPrint('❌ Error loading language: $e');
      _locale = const Locale('en', 'IN');
    }
  }
  
  /// Load translations from JSON assets
  Future<void> _loadTranslations() async {
    try {
      // Load English (fallback)
      final enJson = await rootBundle.loadString('assets/translations/en.json');
      _fallbackTranslations = json.decode(enJson);
      
      // Load current language if not English
      if (_locale.languageCode != 'en') {
        try {
          final langJson = await rootBundle.loadString(
            'assets/translations/${_locale.languageCode}.json',
          );
          _translations = json.decode(langJson);
        } catch (e) {
          debugPrint('⚠️ Using English as fallback for ${_locale.languageCode}');
          _translations = _fallbackTranslations;
        }
      } else {
        _translations = _fallbackTranslations;
      }
      
      debugPrint('📚 Loaded ${_translations.length} translation categories');
    } catch (e) {
      debugPrint('❌ Error loading translations: $e');
      _translations = _fallbackTranslations;
    }
  }
  
  /// Change language
  Future<void> setLanguage(Locale newLocale) async {
    if (_locale.languageCode == newLocale.languageCode) return;
    
    final oldLocale = _locale;
    _locale = newLocale;
    
    // Save to preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', newLocale.languageCode);
    
    // Reload translations
    await _loadTranslations();
    
    debugPrint('🌍 Language changed: ${oldLocale.languageCode} → ${newLocale.languageCode}');
    notifyListeners();
  }
  
  /// Set language by language code
  Future<void> setLanguageByCode(String languageCode) async {
    switch (languageCode) {
      case 'hi':
        await setLanguage(const Locale('hi', 'IN'));
        break;
      case 'en':
      default:
        await setLanguage(const Locale('en', 'IN'));
    }
  }
  
  /// Toggle between English and Hindi
  Future<void> toggleLanguage() async {
    if (isHindi) {
      await setLanguage(const Locale('en', 'IN'));
    } else {
      await setLanguage(const Locale('hi', 'IN'));
    }
  }
  
  /// ✅ ADDED: Check if locale matches
  bool isLocale(String languageCode) {
    return _locale.languageCode == languageCode.toLowerCase();
  }
  
  /// ✅ ADDED: Check locale with country
  bool isLocaleWithCountry(String languageCode, String countryCode) {
    return _locale.languageCode == languageCode.toLowerCase() &&
           _locale.countryCode == countryCode.toUpperCase();
  }
  
  /// Main translation method
  String translate(
    String key, {
    Map<String, dynamic>? params,
    int? count,
  }) {
    // Convert old key to new key if needed
    final String effectiveKey = _oldToNewKeyMap[key] ?? key;
    
    // Track key usage
    _trackKeyUsage(effectiveKey);
    
    // Get raw translation
    String translation = _getRawTranslation(effectiveKey);
    
    // Handle pluralization
    if (count != null) {
      translation = _applyPluralization(translation, count);
    }
    
    // Replace variables
    if (params != null) {
      translation = _replaceVariables(translation, params);
    }
    
    return translation;
  }
  
  /// Simple translation (backward compatibility)
  String tr(String key) => translate(key);
  
  /// Translation with parameters
  String trp(String key, Map<String, dynamic> params) => 
      translate(key, params: params);
  
  /// Get raw translation with fallback
  String _getRawTranslation(String key) {
    try {
      // Split nested keys (e.g., 'app.title')
      final keys = key.split('.');
      
      // Navigate through translation map
      dynamic value = _translations;
      
      for (final k in keys) {
        if (value is Map && value.containsKey(k)) {
          value = value[k];
        } else {
          // Try fallback
          return _getFallbackTranslation(key);
        }
      }
      
      if (value is String) {
        return value;
      }
      
      return _getFallbackTranslation(key);
    } catch (e) {
      debugPrint('❌ Error getting translation for $key: $e');
      return key;
    }
  }
  
  /// Get fallback translation (English)
  String _getFallbackTranslation(String key) {
    try {
      final keys = key.split('.');
      dynamic value = _fallbackTranslations;
      
      for (final k in keys) {
        if (value is Map && value.containsKey(k)) {
          value = value[k];
        } else {
          _trackMissingKey(key);
          return key;
        }
      }
      
      if (value is String) {
        _trackMissingKey(key);
        return value;
      }
      
      _trackMissingKey(key);
      return key;
    } catch (e) {
      return key;
    }
  }
  
  /// Apply pluralization rules (Simplified)
  String _applyPluralization(String translation, int count) {
    // Simple pluralization - just replace count variable
    return translation.replaceAll('{{count}}', count.toString());
  }
  
  /// Replace variables in translation
  String _replaceVariables(String text, Map<String, dynamic> params) {
    String result = text;
    
    params.forEach((key, value) {
      result = result.replaceAll('{{$key}}', value.toString());
    });
    
    return result;
  }
  
  /// Track key usage
  void _trackKeyUsage(String key) {
    _keyUsage[key] = (_keyUsage[key] ?? 0) + 1;
  }
  
  /// Track missing keys
  void _trackMissingKey(String key) {
    if (!_missingKeys.contains(key)) {
      _missingKeys.add(key);
      debugPrint('⚠️ Missing translation: $key for ${_locale.languageCode}');
    }
  }
  
  /// ✅ ADDED: Format number according to locale
  String formatNumber(num value, {int? decimalDigits}) {
    try {
      final formatter = NumberFormat.decimalPattern(currentLocale);
      if (decimalDigits != null) {
        formatter.minimumFractionDigits = decimalDigits;
        formatter.maximumFractionDigits = decimalDigits;
      }
      return formatter.format(value);
    } catch (e) {
      debugPrint('❌ Error formatting number: $e');
      return value.toString();
    }
  }
  
  /// ✅ ADDED: Format percentage
  String formatPercentage(double value) {
    try {
      final formatter = NumberFormat.percentPattern(currentLocale);
      return formatter.format(value);
    } catch (e) {
      debugPrint('❌ Error formatting percentage: $e');
      return '${(value * 100).toStringAsFixed(1)}%';
    }
  }
  
  /// Format currency with locale
  String formatCurrency(double amount, {bool compact = false}) {
    try {
      if (compact) {
        return LocaleFormatters.formatCompactCurrency(
          amount, 
          _locale.toString(),
        );
      }
      return currencyFormatter.format(amount);
    } catch (e) {
      debugPrint('❌ Error formatting currency: $e');
      return '₹${amount.toStringAsFixed(0)}';
    }
  }
  
  /// Format date with locale
  String formatDate(DateTime date, {String? format}) {
    try {
      if (format != null) {
        return DateFormat(format, _locale.languageCode).format(date);
      }
      return dateFormatter.format(date);
    } catch (e) {
      debugPrint('❌ Error formatting date: $e');
      return DateFormat.yMMMd().format(date);
    }
  }
  
  /// ✅ ADDED: Get locale-specific date format
  String get dateFormatPattern {
    if (isHindi) {
      return 'dd/MM/yyyy'; // Hindi format
    } else {
      return 'MM/dd/yyyy'; // English format
    }
  }
  
  /// ✅ ADDED: Format date with locale pattern
  String formatDateWithPattern(DateTime date) {
    return DateFormat(dateFormatPattern, currentLocale).format(date);
  }
  
  /// Get available languages
  List<Map<String, String>> getAvailableLanguages() {
    return [
      {
        'code': 'en',
        'name': 'English',
        'nativeName': 'English',
        'locale': 'en_IN',
        'flag': '🇺🇸',
      },
      {
        'code': 'hi',
        'name': 'Hindi',
        'nativeName': 'हिंदी',
        'locale': 'hi_IN',
        'flag': '🇮🇳',
      },
    ];
  }
  
  /// Get language flag/emoji
  String getLanguageFlag() {
    return isHindi ? '🇮🇳' : '🇺🇸';
  }
  
  /// Get current language display name
  String getCurrentLanguageDisplay() {
    return '${getLanguageFlag()} $currentLanguageName';
  }
  
  /// ✅ ADDED: Get device locale (Fixed deprecation)
  static Locale get deviceLocale {
    // ✅ FIXED: Use PlatformDispatcher instead of deprecated window
    final locale = ui.PlatformDispatcher.instance.locale;
    return Locale(locale.languageCode, locale.countryCode);
  }
  
  /// ✅ ADDED: Check if matches device locale
  bool get matchesDeviceLocale {
    final device = deviceLocale;
    return _locale.languageCode == device.languageCode;
  }
  
  /// ✅ ADDED: Set to device locale
  Future<void> setToDeviceLocale() async {
    final device = deviceLocale;
    // Only set if we support this language
    if (device.languageCode == 'hi' || device.languageCode == 'en') {
      await setLanguage(device);
    } else {
      // Default to English
      await setLanguage(const Locale('en', 'IN'));
    }
  }
  
  /// ✅ ADDED: Supported locales
  static List<Locale> get supportedLocales {
    return [
      const Locale('en', 'IN'), // English India
      const Locale('hi', 'IN'), // Hindi India
    ];
  }
  
  /// ✅ ADDED: Check if locale is supported
  static bool isLocaleSupported(Locale locale) {
    return supportedLocales.any((supported) =>
        supported.languageCode == locale.languageCode);
  }
  
  /// Clear all preferences
  Future<void> clearPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('app_language');
      
      _locale = const Locale('en', 'IN');
      await _loadTranslations();
      
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error clearing preferences: $e');
    }
  }
  
  /// Get usage statistics
  Map<String, dynamic> getUsageStats() {
    String? mostUsedKey;
    int maxCount = 0;
    
    _keyUsage.forEach((key, count) {
      if (count > maxCount) {
        maxCount = count;
        mostUsedKey = key;
      }
    });
    
    return {
      'total_keys_used': _keyUsage.length,
      'missing_keys': _missingKeys.toList(),
      'most_used_key': mostUsedKey,
      'most_used_count': maxCount,
      'current_locale': currentLocale,
      'language': currentLanguageName,
    };
  }
  
  /// Print translation statistics
  void printStatistics() {
    final stats = getUsageStats();
    debugPrint('📊 Language Service Statistics:');
    debugPrint('  Current Language: $currentLanguageName');
    debugPrint('  Current Locale: $currentLocale');
    debugPrint('  Total Keys Used: ${stats['total_keys_used']}');
    debugPrint('  Most Used Key: ${stats['most_used_key']} (${stats['most_used_count']} times)');
    debugPrint('  Missing Keys: ${stats['missing_keys']?.length ?? 0}');
    
    if (stats['missing_keys'] is List && (stats['missing_keys'] as List).isNotEmpty) {
      debugPrint('  Missing Keys List:');
      final missingKeys = (stats['missing_keys'] as List).take(5);
      for (final key in missingKeys) {
        debugPrint('    $key');
      }
    }
  }
  
  /// Check if a translation exists
  bool hasTranslation(String key) {
    final effectiveKey = _oldToNewKeyMap[key] ?? key;
    try {
      final keys = effectiveKey.split('.');
      dynamic value = _translations;
      
      for (final k in keys) {
        if (value is Map && value.containsKey(k)) {
          value = value[k];
        } else {
          return false;
        }
      }
      
      return value is String;
    } catch (e) {
      return false;
    }
  }
  
  /// Reset usage statistics
  void resetStatistics() {
    _keyUsage.clear();
    _missingKeys.clear();
    debugPrint('✅ Translation statistics reset');
  }
}