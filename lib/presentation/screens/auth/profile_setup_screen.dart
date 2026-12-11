import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../providers/auth_profile_provider.dart';
import '../../widgets/auth_widgets.dart';

/// Screen where users set up their profile after creating an account or logging in.
/// Open with arguments {'isEdit': true} when accessed from settings to edit.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _medicalNoteController = TextEditingController();
  bool _isSaving = false;

  static const List<String> _pakistaniCities = [
    'Lahore',
    'Karachi',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Faisalabad',
    'Multan',
    'Quetta',
    'Sialkot',
    'Gujranwala',
    'Hyderabad',
    'Abbottabad',
    'Bahawalpur',
    'Sargodha',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProfileProvider>().profile;
    _nameController.text = profile?.name ?? '';
    _phoneController.text = profile?.phone ?? '';
    _cityController.text = profile?.city ?? '';
    _medicalNoteController.text = profile?.medicalNote ?? '';

    _nameController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _medicalNoteController.dispose();
    super.dispose();
  }

  bool get _isEdit {
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    return args is Map && args['isEdit'] == true;
  }

  String _getInitials() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) return 'SA';
    final List<String> parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts[0].isNotEmpty) {
      final String first = parts[0];
      return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'SA';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final bool isEdit = _isEdit;
    final AuthProfileProvider profile = context.read<AuthProfileProvider>();

    setState(() => _isSaving = true);
    await profile.saveProfile(
      name: _nameController.text,
      phone: _phoneController.text,
      city: _cityController.text,
      medicalNote: _medicalNoteController.text,
    );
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

  void _showCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text(
                  'Select your city',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
              ),
              const Divider(height: 1, color: AuthColors.line),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _pakistaniCities.length,
                  itemBuilder: (context, index) {
                    final String city = _pakistaniCities[index];
                    final bool selected = _cityController.text == city;
                    return ListTile(
                      title: Text(
                        city,
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400,
                          color: selected ? AuthColors.ink : AuthColors.ink2,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_rounded,
                              color: AuthColors.ink)
                          : null,
                      onTap: () {
                        setState(() => _cityController.text = city);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: 1.5),
      );

  @override
  Widget build(BuildContext context) {
    final bool isEdit = _isEdit;

    return Scaffold(
      backgroundColor: AuthColors.bg,
      appBar: isEdit ? AppBar(title: const Text('Your profile')) : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isEdit) ...[
                  _buildStepIndicator(),
                  const SizedBox(height: 24),
                ],
                const Text(
                  'Set up your profile',
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Guardians see this when you send an alert.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AuthColors.ink2,
                  ),
                ),
                const SizedBox(height: 24),
                Center(child: _buildAvatar()),
                const SizedBox(height: 24),
                AuthTextField(
                  label: 'Full name',
                  controller: _nameController,
                  icon: Icons.person_outline_rounded,
                  hint: 'Sameer Ahmed',
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) {
                    if ((v ?? '').trim().length < 2) {
                      return 'Enter your full name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  label: 'Mobile number',
                  controller: _phoneController,
                  icon: Icons.phone_outlined,
                  hint: '+92 300 123 4567',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                _buildCityField(),
                const SizedBox(height: 16),
                _buildMedicalNoteField(),
                const SizedBox(height: 28),
                AuthPrimaryButton(
                  label: isEdit ? 'Save changes' : 'Save and continue',
                  loading: _isSaving,
                  onPressed: _save,
                ),
                if (isEdit) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () async {
                        final profile = context.read<AuthProfileProvider>();
                        await profile.signOut();
                        if (!context.mounted) return;
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.login,
                          (route) => false,
                        );
                      },
                      child: const Text('Sign out'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AuthColors.ink,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AuthColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AuthColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Expanded(
              child: Text(
                'Profile',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.ink,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Guardians',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AuthColors.ink2,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Permissions',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AuthColors.ink2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Stack(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(
            color: Color(0xFFE8EEFF),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              _getInitials(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2B3A67),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content:
                      Text('Profile photo upload coming in the next update.'),
                ),
              );
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AuthColors.ink,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCityField() {
    final String city = _cityController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'City',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink2,
          ),
        ),
        const SizedBox(height: 7),
        InkWell(
          onTap: _showCityPicker,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
              prefixIcon: const Icon(Icons.location_on_outlined,
                  size: 20, color: AuthColors.icon),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 44, minHeight: 20),
              suffixIcon: const Icon(Icons.chevron_right_rounded,
                  size: 22, color: AuthColors.icon),
              enabledBorder: _border(AuthColors.line),
              focusedBorder: _border(AuthColors.ink),
            ),
            child: Text(
              city.isNotEmpty ? city : 'Select your city',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: city.isNotEmpty ? AuthColors.ink : AuthColors.hint,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMedicalNoteField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Medical note (optional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink2,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: _medicalNoteController,
          maxLines: 3,
          cursorColor: AuthColors.ink,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AuthColors.ink,
          ),
          decoration: InputDecoration(
            hintText: 'Allergies or conditions guardians should know',
            hintStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: AuthColors.hint,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            enabledBorder: _border(AuthColors.line),
            focusedBorder: _border(AuthColors.ink),
          ),
        ),
      ],
    );
  }
}
