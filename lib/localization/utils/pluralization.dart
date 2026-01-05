/// Simple pluralization helper
class PluralizationHelper {
  /// Gets plural form for a given count
  static String getPluralForm({
    required int count,
    required String languageCode,
  }) {
    // Simple pluralization rules
    if (languageCode == 'en') {
      return count == 1 ? 'one' : 'other';
    } else {
      // Hindi and other languages
      return count == 1 ? 'one' : 'other';
    }
  }
}