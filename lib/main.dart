import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_personal_safety_app/core/constants/app_strings.dart';
import 'package:smart_personal_safety_app/core/routes/app_routes.dart';
import 'package:smart_personal_safety_app/core/theme/app_theme.dart';
import 'package:smart_personal_safety_app/providers/auth_profile_provider.dart';
import 'package:smart_personal_safety_app/providers/guardian_provider.dart';
import 'package:smart_personal_safety_app/providers/sos_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
