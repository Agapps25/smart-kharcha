import 'package:flutter/foundation.dart';

class AnalyticsService {
  // Event names
  static const String appOpened = 'app_opened';
  static const String transactionAdded = 'transaction_added';
  static const String transactionUpdated = 'transaction_updated';
  static const String transactionDeleted = 'transaction_deleted';
  static const String exportGenerated = 'export_generated';
  static const String languageChanged = 'language_changed';
  static const String filterApplied = 'filter_applied';
  static const String reportViewed = 'report_viewed';
  static const String settingsChanged = 'settings_changed';
  static const String errorOccurred = 'error_occurred';

  // Initialize analytics (call this in main.dart)
  static Future<void> initialize() async {
    // Initialize your analytics SDK here (Firebase, Mixpanel, etc.)
    if (kDebugMode) {
      debugPrint('📊 Analytics initialized');
    }
  }

  // Track custom event
  static void logEvent(String eventName, {Map<String, dynamic>? parameters}) {
    // Implement your analytics SDK call here
    if (kDebugMode) {
      debugPrint('📊 ANALYTICS EVENT: $eventName');
      if (parameters != null) {
        debugPrint('   Parameters: $parameters');
      }
    }
    
    // Example Firebase implementation (uncomment and configure):
    /*
    await FirebaseAnalytics.instance.logEvent(
      name: eventName,
      parameters: parameters,
    );
    */
  }

  // Track screen view
  static void logScreenView(String screenName) {
    logEvent('screen_view', parameters: {'screen_name': screenName});
    
    // Example Firebase implementation:
    /*
    await FirebaseAnalytics.instance.logScreenView(
      screenName: screenName,
    );
    */
  }

  // Track user properties
  static void setUserProperty(String property, String value) {
    if (kDebugMode) {
      debugPrint('📊 USER PROPERTY: $property = $value');
    }
    
    // Example Firebase implementation:
    /*
    await FirebaseAnalytics.instance.setUserProperty(
      name: property,
      value: value,
    );
    */
  }

  // Track transaction related events
  static void logTransactionAdded({required double amount, required String category}) {
    logEvent(transactionAdded, parameters: {
      'amount': amount,
      'category': category,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logTransactionUpdated({required String transactionId}) {
    logEvent(transactionUpdated, parameters: {
      'transaction_id': transactionId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logTransactionDeleted({required String transactionId}) {
    logEvent(transactionDeleted, parameters: {
      'transaction_id': transactionId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // Track export events
  static void logExportGenerated({required String format, required int transactionCount}) {
    logEvent(exportGenerated, parameters: {
      'format': format,
      'transaction_count': transactionCount,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // Track language change
  static void logLanguageChanged({required String languageCode}) {
    logEvent(languageChanged, parameters: {
      'language': languageCode,
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    setUserProperty('preferred_language', languageCode);
  }

  // Track filter usage
  static void logFilterApplied({required String filterType, String? filterValue}) {
    logEvent(filterApplied, parameters: {
      'filter_type': filterType,
      'filter_value': filterValue,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // Track errors
  static void logError({required String error, required String context, StackTrace? stackTrace}) {
    logEvent(errorOccurred, parameters: {
      'error': error,
      'context': context,
      'stack_trace': stackTrace?.toString().substring(0, 500),
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // Track app lifecycle
  static void logAppOpened() {
    logEvent(appOpened, parameters: {
      'timestamp': DateTime.now().toIso8601String(),
      'platform': defaultTargetPlatform.toString(),
    });
  }

  // Clear analytics data (for testing/debugging)
  static Future<void> clearAnalyticsData() async {
    if (kDebugMode) {
      debugPrint('📊 Analytics data cleared');
    }
    
    // Example Firebase implementation:
    /*
    await FirebaseAnalytics.instance.resetAnalyticsData();
    */
  }

  // Enable/disable analytics (for GDPR compliance)
  static Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    if (kDebugMode) {
      debugPrint('📊 Analytics collection: $enabled');
    }
    
    // Example Firebase implementation:
    /*
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
    */
  }
}