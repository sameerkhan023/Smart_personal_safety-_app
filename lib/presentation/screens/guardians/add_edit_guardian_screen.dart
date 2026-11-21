import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/phone_helper.dart';
import '../../../data/models/guardian_model.dart';
import '../../../providers/guardian_provider.dart';

/// Add a guardian, or edit one (pass a GuardianModel as route arguments).
class AddEditGuardianScreen extends StatefulWidget {
  const AddEditGuardianScreen({super.key});

  @override
  State<AddEditGuardianScreen> createState() => _AddEditGuardianScreenState();
}

class _AddEditGuardianScreenState extends State<AddEditGuardianScreen> {
  static const List<String> _relations = [
    'Mother',
    'Father',
    'Brother',
    'Sister',
    'Husband',
    'Friend',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _relationController = TextEditingController(text: 'Guardian');

  GuardianModel? _editing;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is GuardianModel) {
      _editing = args;
      _nameController.text = args.name;
      _phoneController.text = args.phoneNumber;
      _relationController.text = args.relation;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, {String? helper, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final GuardianProvider provider = context.read<GuardianProvider>();
    final GuardianModel? editing = _editing;

    setState(() => _isSaving = true);

    final String? error = editing == null
        ? await provider.addGuardian(
            name: _nameController.text,
            phoneNumber: _phoneController.text,
            relation: _relationController.text,
          )
        : await provider.updateGuardian(
            id: editing.id,
            name: _nameController.text,
            phoneNumber: _phoneController.text,
            relation: _relationController.text,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = _editing != null;
    final String selected = _relationController.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit guardian' : 'Add guardian')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(fontSize: 18),
                  decoration: _decoration(
                    'Guardian name',
                    icon: Icons.person_outline_rounded,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the guardian name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(fontSize: 18),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
                  ],
                  decoration: _decoration(
                    'Phone number',
                    helper: 'Example: 03001234567 or +923001234567',
                    icon: Icons.phone_outlined,
                  ),
                  validator: (value) {
                    final String normalized =
                        PhoneHelper.normalize(value ?? '');
                    if (!PhoneHelper.isValid(normalized)) {
                      return 'Enter a full number, e.g. 03001234567';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _relationController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 18),
                  onChanged: (_) => setState(() {}),
                  decoration: _decoration(
                    'Relation',
                    icon: Icons.favorite_border_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final String r in _relations)
                      ChoiceChip(
                        label: Text(r),
                        selected: selected == r.toLowerCase(),
                        onSelected: (_) {
                          setState(() => _relationController.text = r);
                        },
                      ),
                  ],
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
                        : Text(isEdit ? 'Save changes' : 'Save guardian'),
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
