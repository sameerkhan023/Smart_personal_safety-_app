import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../providers/auth_profile_provider.dart';
import '../../../../services/auth_service/auth_service.dart';
import '../../../widgets/auth_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _agreed = true;
  bool _showTermsError = false;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    if ((v ?? '').trim().length < 2) return 'Enter your full name.';
    return null;
  }

  String? _validatePhone(String? v) {
    final String value = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (value.isEmpty) return 'Enter your mobile number.';
    if (!RegExp(r'^(\+92|0)?3\d{9}$').hasMatch(value)) {
      return 'Enter a valid Pakistani mobile number.';
    }
    return null;
  }

  String? _validateEmail(String? v) {
    final String value = (v ?? '').trim();
    if (value.isEmpty) return 'Enter your email.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? v) {
    final String value = v ?? '';
    if (value.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'\d').hasMatch(value)) return 'Include at least one number.';
    return null;
  }

  Future<void> _createAccount() async {
    FocusScope.of(context).unfocus();
    final bool valid = _formKey.currentState?.validate() ?? false;
    setState(() => _showTermsError = !_agreed);
    if (!valid || !_agreed) return;

    setState(() => _loading = true);
    try {
      await AuthService().createEmailAccount(
        email: _email.text,
        password: _password.text,
        name: _name.text,
      );
      if (!mounted) return;
      final AuthProfileProvider profile = context.read<AuthProfileProvider>();
      await profile.prefillFromSignup(_name.text, _phone.text);
      await profile.setLoggedIn(true);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.profileSetup,
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not create your account.')),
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

  @override
  Widget build(BuildContext context) {
    const TextStyle bold = TextStyle(
      fontWeight: FontWeight.w700,
      color: AuthColors.ink,
    );

    return Scaffold(
      backgroundColor: AuthColors.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AuthBackButton(),
                      const SizedBox(height: 10),
                      const AuthHeading(
                        title: 'Create your account',
                        subtitle: 'It takes less than a minute.',
                      ),
                      const SizedBox(height: 14),
                      AuthTextField(
                        label: 'Full name',
                        controller: _name,
                        icon: Icons.person_outline_rounded,
                        hint: 'Your full name',
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        validator: _validateName,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Mobile number',
                        controller: _phone,
                        icon: Icons.phone_outlined,
                        hint: '+92 300 123 4567',
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        validator: _validatePhone,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Email',
                        controller: _email,
                        icon: Icons.mail_outline_rounded,
                        hint: 'name@email.com',
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Password',
                        controller: _password,
                        icon: Icons.lock_outline_rounded,
                        hint: 'Create a password',
                        obscure: true,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.done,
                        validator: _validatePassword,
                        onSubmitted: (_) => _createAccount(),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Use 8 or more characters with a number.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AuthColors.ink2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AuthCheckbox(
                        value: _agreed,
                        onChanged: (v) => setState(() {
                          _agreed = v;
                          if (v) _showTermsError = false;
                        }),
                        label: const TextSpan(
                          text: 'I agree to the ',
                          children: [
                            TextSpan(text: 'Terms', style: bold),
                            TextSpan(text: ' and '),
                            TextSpan(text: 'Privacy Policy', style: bold),
                            TextSpan(
                              text: ', and allow alerts to go to my guardians.',
                            ),
                          ],
                        ),
                      ),
                      if (_showTermsError)
                        const Padding(
                          padding: EdgeInsets.only(top: 8, left: 34),
                          child: Text(
                            'Please accept to continue.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AuthColors.red,
                            ),
                          ),
                        ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      AuthPrimaryButton(
                        label: 'Create account',
                        loading: _loading,
                        onPressed: _createAccount,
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