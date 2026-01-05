import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  // Theme Settings
  ThemeMode _themeMode = ThemeMode.light;
  bool _isDarkMode = false;
  
  // Currency Settings
  String _currencySymbol = '₹';
  String _currencyCode = 'INR';
  
  // Language Settings (for future use - currently using LanguageService)
  String _appLanguage = 'en';
  
  // Date Format Settings
  String _dateFormat = 'dd/MM/yyyy';
  
  // Budget Settings
  double? _monthlyBudget;
  bool _budgetNotifications = true;
  
  // Backup Settings
  bool _autoBackup = false;
  bool _backupToCloud = false;
  
  // Security Settings
  bool _requireAuth = false;
  bool _hideAmounts = false;
  
  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _isDarkMode;
  String get currencySymbol => _currencySymbol;
  String get currencyCode => _currencyCode;
  String get appLanguage => _appLanguage;
  String get dateFormat => _dateFormat;
  double? get monthlyBudget => _monthlyBudget;
  bool get budgetNotifications => _budgetNotifications;
  bool get autoBackup => _autoBackup;
  bool get backupToCloud => _backupToCloud;
  bool get requireAuth => _requireAuth;
  bool get hideAmounts => _hideAmounts;
  
  // Default locale for NumberFormat
  String get locale => _appLanguage == 'hi' ? 'hi_IN' : 'en_IN';
  
  // Initialize settings from SharedPreferences
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      _themeMode = ThemeMode.values[prefs.getInt('themeMode') ?? 0];
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _currencySymbol = prefs.getString('currencySymbol') ?? '₹';
      _currencyCode = prefs.getString('currencyCode') ?? 'INR';
      _appLanguage = prefs.getString('appLanguage') ?? 'en';
      _dateFormat = prefs.getString('dateFormat') ?? 'dd/MM/yyyy';
      _monthlyBudget = prefs.getDouble('monthlyBudget');
      _budgetNotifications = prefs.getBool('budgetNotifications') ?? true;
      _autoBackup = prefs.getBool('autoBackup') ?? false;
      _backupToCloud = prefs.getBool('backupToCloud') ?? false;
      _requireAuth = prefs.getBool('requireAuth') ?? false;
      _hideAmounts = prefs.getBool('hideAmounts') ?? false;
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }
  
  // Theme Settings
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    _isDarkMode = mode == ThemeMode.dark;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
    await prefs.setBool('isDarkMode', _isDarkMode);
    
    notifyListeners();
  }
  
  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    _isDarkMode = _themeMode == ThemeMode.dark;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', _themeMode.index);
    await prefs.setBool('isDarkMode', _isDarkMode);
    
    notifyListeners();
  }
  
  // Currency Settings
  Future<void> setCurrency(String symbol, String code) async {
    _currencySymbol = symbol;
    _currencyCode = code;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currencySymbol', symbol);
    await prefs.setString('currencyCode', code);
    
    notifyListeners();
  }
  
  // Language Settings
  Future<void> setAppLanguage(String languageCode) async {
    _appLanguage = languageCode;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('appLanguage', languageCode);
    
    notifyListeners();
  }
  
  // Date Format Settings
  Future<void> setDateFormat(String format) async {
    _dateFormat = format;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dateFormat', format);
    
    notifyListeners();
  }
  
  // Budget Settings
  Future<void> setMonthlyBudget(double? budget) async {
    _monthlyBudget = budget;
    
    final prefs = await SharedPreferences.getInstance();
    if (budget != null) {
      await prefs.setDouble('monthlyBudget', budget);
    } else {
      await prefs.remove('monthlyBudget');
    }
    
    notifyListeners();
  }
  
  Future<void> setBudgetNotifications(bool enabled) async {
    _budgetNotifications = enabled;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('budgetNotifications', enabled);
    
    notifyListeners();
  }
  
  // Backup Settings
  Future<void> setAutoBackup(bool enabled) async {
    _autoBackup = enabled;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoBackup', enabled);
    
    notifyListeners();
  }
  
  Future<void> setBackupToCloud(bool enabled) async {
    _backupToCloud = enabled;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('backupToCloud', enabled);
    
    notifyListeners();
  }
  
  // Security Settings
  Future<void> setRequireAuth(bool required) async {
    _requireAuth = required;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('requireAuth', required);
    
    notifyListeners();
  }
  
  Future<void> setHideAmounts(bool hide) async {
    _hideAmounts = hide;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hideAmounts', hide);
    
    notifyListeners();
  }
  
  // Reset all settings to defaults
  Future<void> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Clear all settings
    await prefs.clear();
    
    // Reset to defaults
    _themeMode = ThemeMode.light;
    _isDarkMode = false;
    _currencySymbol = '₹';
    _currencyCode = 'INR';
    _appLanguage = 'en';
    _dateFormat = 'dd/MM/yyyy';
    _monthlyBudget = null;
    _budgetNotifications = true;
    _autoBackup = false;
    _backupToCloud = false;
    _requireAuth = false;
    _hideAmounts = false;
    
    // Save defaults
    await prefs.setInt('themeMode', _themeMode.index);
    await prefs.setString('currencySymbol', _currencySymbol);
    await prefs.setString('currencyCode', _currencyCode);
    await prefs.setString('appLanguage', _appLanguage);
    await prefs.setString('dateFormat', _dateFormat);
    await prefs.setBool('budgetNotifications', _budgetNotifications);
    
    notifyListeners();
  }
  
  // Export settings as Map
  Map<String, dynamic> toMap() {
    return {
      'themeMode': _themeMode.name,
      'isDarkMode': _isDarkMode,
      'currencySymbol': _currencySymbol,
      'currencyCode': _currencyCode,
      'appLanguage': _appLanguage,
      'dateFormat': _dateFormat,
      'monthlyBudget': _monthlyBudget,
      'budgetNotifications': _budgetNotifications,
      'autoBackup': _autoBackup,
      'backupToCloud': _backupToCloud,
      'requireAuth': _requireAuth,
      'hideAmounts': _hideAmounts,
    };
  }
}