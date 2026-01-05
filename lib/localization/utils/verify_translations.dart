import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';  // ✅ debugPrint के लिए

/// Utility to verify all translations are present
/// This is a development-only tool, not used in production
class TranslationVerifier {
  /// Verify all translations exist in JSON files
  static Future<void> verifyTranslations() async {
    final oldKeys = [
      'app_title', 'balance', 'net_balance', 'income', 'expense',
      'new_entry', 'save', 'cancel', 'update', 'edit_entry', 'undo',
      'delete', 'delete_all', 'search_hint', 'no_data', 'delete_msg',
      'no_transactions', 'today', 'weekly', 'monthly', 'all', 'all_time',
      'amount', 'title_hint', 'category', 'payment_mode', 'reports',
      'spending_by_category', 'total_income', 'total_expense', 'category_details',
      'settings', 'general', 'language', 'export_pdf', 'export_excel',
      'export_success', 'support', 'contact_us', 'privacy_policy',
      'terms_of_service', 'clear_data', 'confirm', 'clear_warning', 'ok',
      'skip', 'next', 'get_started', 'food', 'transport', 'shopping',
      'bills', 'entertainment', 'health', 'education', 'other', 'cash',
      'card', 'upi', 'online', 'all_transactions', 'filter_by', 'sort_by',
      'newest_first', 'oldest_first', 'high_to_low', 'low_to_high',
      'type_filter', 'date', 'select_period', 'custom_period', 'clear_filter',
      'add_transaction', 'edit_transaction', 'description', 'enter_amount',
      'amount_required', 'title_required', 'welcome', 'recent_transactions',
      'view_all', 'add_first_transaction', 'income_type', 'expense_type',
      'select_type', 'transactions'
    ];

    debugPrint('📊 Total old keys: ${oldKeys.length}');
    
    // Load new JSON
    final enJson = await rootBundle.loadString('assets/translations/en.json');
    final hiJson = await rootBundle.loadString('assets/translations/hi.json');
    
    final enMap = json.decode(enJson) as Map<String, dynamic>;
    final hiMap = json.decode(hiJson) as Map<String, dynamic>;
    
    // Check all old keys
    final missingInEn = <String>[];
    final missingInHi = <String>[];
    
    for (final oldKey in oldKeys) {
      final newKey = _convertOldKeyToNew(oldKey);
      if (!_hasKey(enMap, newKey)) {
        missingInEn.add('$oldKey → $newKey');
      }
      if (!_hasKey(hiMap, newKey)) {
        missingInHi.add('$oldKey → $newKey');
      }
    }
    
    debugPrint('\n✅ English Translations:');
    debugPrint('   Total: ${_countKeys(enMap)} keys');
    if (missingInEn.isEmpty) {
      debugPrint('   ✅ All keys present!');
    } else {
      debugPrint('   ❌ Missing ${missingInEn.length} keys:');
      for (final key in missingInEn) {
        debugPrint('      $key');
      }
    }
    
    debugPrint('\n✅ Hindi Translations:');
    debugPrint('   Total: ${_countKeys(hiMap)} keys');
    if (missingInHi.isEmpty) {
      debugPrint('   ✅ All keys present!');
    } else {
      debugPrint('   ❌ Missing ${missingInHi.length} keys:');
      for (final key in missingInHi) {
        debugPrint('      $key');
      }
    }
  }

  static int _countKeys(Map<String, dynamic> map) {
    int count = 0;
    void countRecursive(dynamic value) {
      if (value is Map) {
        value.forEach((key, val) {
          if (val is String) {
            count++;
          } else if (val is Map) {
            countRecursive(val);
          }
        });
      }
    }
    countRecursive(map);
    return count;
  }

  static bool _hasKey(Map<String, dynamic> json, String key) {
    final parts = key.split('.');
    dynamic current = json;
    
    for (final part in parts) {
      if (current is Map && current.containsKey(part)) {
        current = current[part];
      } else {
        return false;
      }
    }
    
    return current is String;
  }

  static String _convertOldKeyToNew(String oldKey) {
    final mapping = {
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
    
    return mapping[oldKey] ?? oldKey;
  }
}