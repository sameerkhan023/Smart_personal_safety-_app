import 'package:flutter/material.dart';
import '../../presentation/screens/auth/profile_setup_screen.dart';
import '../../presentation/screens/guardians/add_edit_guardian_screen.dart';
import '../../presentation/screens/guardians/guardians_list_screen.dart';
import '../../presentation/screens/home/active_emergency_screen.dart';
import '../../presentation/screens/home/sos_home_screen.dart';
import '../../presentation/screens/onboarding/permissions_screen.dart';
import '../../presentation/screens/onboarding/splash_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String profileSetup = '/profile-setup';
  static const String permissions = '/permissions';
  static const String sosHome = '/sos-home';
  static const String activeEmergency = '/active-emergency';
  static const String guardiansList = '/guardians-list';
  static const String addEditGuardian = '/add-edit-guardian';

  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    profileSetup: (context) => const ProfileSetupScreen(),
    permissions: (context) => const PermissionsScreen(),
    sosHome: (context) => const SosHomeScreen(),
    activeEmergency: (context) => const ActiveEmergencyScreen(),
    guardiansList: (context) => const GuardiansListScreen(),
    addEditGuardian: (context) => const AddEditGuardianScreen(),
  };
}
