import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../providers/auth_profile_provider.dart';
import '../../../../services/auth_service/auth_service.dart';
import '../../../widgets/auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? v) {
    final String value = (v ?? '').trim();
    if (value.isEmpty) return 'Enter your phone number or email.';
    final bool isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    final bool isPhone =
    RegExp(r'^(\+92|0)?3\d{9}$').hasMatch(value.replaceAll(RegExp(r'[\s-]'), ''));
    if (!isEmail && !isPhone) return 'Enter a valid phone number or email.';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter your password.';
    return null;
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    try {
      await AuthService().signInWithEmail(
        email: _identifier.text,
        password: _password.text,
      );
      if (!mounted) return;
      final AuthProfileProvider profile = context.read<AuthProfileProvider>();
      await profile.setLoggedIn(true);
      if (!mounted) return;
      final String route = AppRoutes.nextRouteFor(profile);
      Navigator.pushNamedAndRemoveUntil(
        context,
        route,
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Could not sign in. Check your details and try again.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Shows the real error (e.g. permission-denied) while you are testing.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature is coming in the next update.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 12),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AuthLogoBadge(),
                      const SizedBox(height: 26),
                      const AuthHeading(
                        title: 'Welcome back',
                        subtitle: 'Sign in to keep your guardians connected.',
                      ),
                      const SizedBox(height: 26),
                      AuthTextField(
                        label: 'Phone or email',
                        controller: _identifier,
                        icon: Icons.mail_outline_rounded,
                        hint: 'name@email.com or 03XX XXXXXXX',
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: _validateIdentifier,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Password',
                        controller: _password,
                        icon: Icons.lock_outline_rounded,
                        hint: 'Your password',
                        obscure: true,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        validator: _validatePassword,
                        onSubmitted: (_) => _signIn(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _comingSoon('Password reset'),
                          style: TextButton.styleFrom(
                            foregroundColor: AuthColors.ink,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            minimumSize: const Size(44, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      AuthPrimaryButton(
                        label: 'Sign in',
                        loading: _loading,
                        onPressed: _signIn,
                      ),
                      const SizedBox(height: 22),
                      const AuthOrDivider(),
                      const SizedBox(height: 22),
                      AuthOutlineButton(
                        label: 'Continue with phone OTP',
                        icon: Icons.phone_outlined,
                        onPressed: () => _comingSoon('Phone OTP sign-in'),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      AuthFooterLink(
                        prefix: 'New here?',
                        action: 'Create account',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.signup),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}