import '../constants/app_constants.dart';

/// Phone number cleaning + validation, so SMS always goes to a proper
/// international number and duplicates can be detected.
class PhoneHelper {
  PhoneHelper._();

  /// "0300-1234567" -> "+923001234567", "00923001234567" -> "+923001234567"
  static String normalize(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final bool hasPlus = trimmed.startsWith('+');
    final String digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    if (hasPlus) return '+$digits';
    if (digits.startsWith('00') && digits.length > 2) {
      return '+${digits.substring(2)}';
    }

    final String cc = AppConstants.defaultCountryCode.replaceAll('+', '');
    if (digits.startsWith('0')) return '+$cc${digits.substring(1)}';
    if (digits.startsWith(cc) && digits.length >= cc.length + 9) {
      return '+$digits';
    }
    if (digits.length == 10) return '+$cc$digits';

    return digits;
  }

  /// Valid international format after normalize(): + and 8 to 15 digits.
  static bool isValid(String normalized) {
    return RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(normalized);
  }

  /// Two numbers are the same if their last 10 digits match.
  static bool isSameNumber(String a, String b) {
    final String da = normalize(a).replaceAll('+', '');
    final String db = normalize(b).replaceAll('+', '');
    if (da.isEmpty || db.isEmpty) return false;
    const int n = 10;
    final String la = da.length > n ? da.substring(da.length - n) : da;
    final String lb = db.length > n ? db.substring(db.length - n) : db;
    return la == lb;
  }
}
