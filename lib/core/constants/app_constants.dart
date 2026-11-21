/// App-wide constants. Change values here, not inside screens/services.
class AppConstants {
  AppConstants._();

  static const String appName = 'Smart Personal Safety';

  /// Must match the channel name used in MainActivity.kt
  static const String smsChannel = 'com.safety.app/direct_sms';

  /// Used when a guardian number is saved without a country code
  /// (e.g. 03001234567 becomes +923001234567).
  static const String defaultCountryCode = '+92';

  /// Seconds the user gets to cancel an accidental SOS.
  static const int sosCountdownSeconds = 5;

  /// Maximum number of guardians (each one costs an SMS).
  static const int maxGuardians = 5;

  /// How long we wait for a fresh, accurate GPS fix.
  static const Duration accurateLocationTimeout = Duration(seconds: 15);

  /// A last-known location older than this is called "stale" in the SMS.
  static const int staleLocationMinutes = 2;

  /// If the accurate fix differs from the first one by more than this,
  /// guardians get a second "location update" SMS.
  static const double followUpDistanceMeters = 50;

  static const Duration splashDuration = Duration(milliseconds: 2200);
}
