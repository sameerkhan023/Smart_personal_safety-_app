import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_personal_safety_app/core/constants/app_strings.dart';
import 'package:smart_personal_safety_app/core/routes/app_routes.dart';
import 'package:smart_personal_safety_app/core/theme/app_theme.dart';
import 'package:smart_personal_safety_app/firebase_options.dart';
import 'package:smart_personal_safety_app/providers/auth_profile_provider.dart';
import 'package:smart_personal_safety_app/providers/guardian_provider.dart';
import 'package:smart_personal_safety_app/providers/sos_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SmartSafetyApp());
}

class SmartSafetyApp extends StatelessWidget {
  const SmartSafetyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProfileProvider()),
        ChangeNotifierProvider(create: (_) => GuardianProvider()),
        ChangeNotifierProvider(create: (_) => SosProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppStrings.appTitle,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.splash,
        routes: AppRoutes.routes,
      ),
    );
  }
}