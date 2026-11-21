import 'package:url_launcher/url_launcher.dart';

/// Opens the phone dialer with a number (no CALL_PHONE permission needed).
class HelplineCallService {
  Future<bool> dial(String number) async {
    final String cleaned = number.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return false;
    try {
      return await launchUrl(
        Uri(scheme: 'tel', path: cleaned),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
