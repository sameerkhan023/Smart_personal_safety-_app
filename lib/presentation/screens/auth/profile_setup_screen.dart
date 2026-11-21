import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../providers/auth_profile_provider.dart';

/// First launch: asks for the user's name (it is written in the alert SMS).
/// Open it with arguments {'isEdit': true} to edit the name later.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final String existing =
        context.read<AuthProfileProvider>().profile?.name ?? '';
    _nameController.text = existing;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _isEdit {
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    return args is Map && args['isEdit'] == true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final bool isEdit = _isEdit;
    final AuthProfileProvider profile = context.read<AuthProfileProvider>();

    setState(() => _isSaving = true);
    await profile.saveName(_nameController.text);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (isEdit) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(
        context,
        profile.permissionsOnboardingDone
            ? AppRoutes.sosHome
            : AppRoutes.permissions,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = _isEdit;

    return Scaffold(
      appBar: isEdit ? AppBar(title: const Text('Your profile')) : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isEdit) ...[
                  const SizedBox(height: 24),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'What should we call you?',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                ],
                const Text(
                  'Your name is written in the emergency SMS, so your '
                  'guardians know exactly who needs help.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(
                    labelText: 'Your name',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().length < 2) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(isEdit ? 'Save name' : 'Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
