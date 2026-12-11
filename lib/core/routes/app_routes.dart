import 'package:flutter/material.dart';

import '../../presentation/screens/auth/login_screen/login_screen.dart';
import '../../presentation/screens/auth/profile_setup_screen.dart';

import '../../presentation/screens/auth/sign_up/sign_up_screen.dart';
import '../../presentation/screens/guardians/add_edit_guardian_screen.dart';
import '../../presentation/screens/guardians/guardians_list_screen.dart';
import '../../presentation/screens/home/active_emergency_screen.dart';
import '../../presentation/screens/home/sos_home_screen.dart';
import '../../presentation/screens/onboarding/permissions_screen.dart';
import '../../presentation/screens/onboarding/splash_screen.dart';
import '../../providers/auth_profile_provider.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String profileSetup = '/profile-setup';
  static const String permissions = '/permissions';
  static const String sosHome = '/sos-home';
  static const String activeEmergency = '/active-emergency';
  static const String guardiansList = '/guardians-list';
  static const String addEditGuardian = '/add-edit-guardian';

  /// Decides the next screen based on login session and onboarding completion.
  static String nextRouteFor(AuthProfileProvider profile) {
    if (!profile.isLoggedIn) {
      return login;
    }
    if (!profile.hasProfile) {
      return profileSetup;
    }
    if (!profile.permissionsOnboardingDone) {
      return permissions;
    }
    return sosHome;
  }

  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    login: (context) => const LoginScreen(),
    signup: (context) => const SignupScreen(),
    profileSetup: (context) => const ProfileSetupScreen(),
    permissions: (context) => const PermissionsScreen(),
    sosHome: (context) => const SosHomeScreen(),
    activeEmergency: (context) => const ActiveEmergencyScreen(),
    guardiansList: (context) => const GuardiansListScreen(),
    addEditGuardian: (context) => const AddEditGuardianScreen(),
  };
}