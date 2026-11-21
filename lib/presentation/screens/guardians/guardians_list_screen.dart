import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../data/models/guardian_model.dart';
import '../../../providers/guardian_provider.dart';
import '../../widgets/guardian_card.dart';

class GuardiansListScreen extends StatefulWidget {
  const GuardiansListScreen({super.key});

  @override
  State<GuardiansListScreen> createState() => _GuardiansListScreenState();
}

class _GuardiansListScreenState extends State<GuardiansListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<GuardianProvider>().loadGuardians();
      }
    });
  }

  Future<void> _confirmDelete(GuardianModel guardian) async {
    final GuardianProvider provider = context.read<GuardianProvider>();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove guardian?'),
        content: Text(
          '${guardian.name} will no longer receive your SOS alerts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.removeGuardian(guardian.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency guardians')),
      floatingActionButton: Consumer<GuardianProvider>(
        builder: (context, provider, _) {
          if (!provider.canAddMore) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.addEditGuardian),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Add guardian'),
          );
        },
      ),
      body: Consumer<GuardianProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final List<GuardianModel> guardians = provider.guardians;

          if (guardians.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        size: 44,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No guardians yet',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add someone you trust. They get an SMS with your '
                      'location whenever you press SOS.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.addEditGuardian,
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Add your first guardian'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  '${guardians.length} of ${AppConstants.maxGuardians} guardians. '
                  'They all receive your SOS alert.',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (final GuardianModel g in guardians)
                GuardianCard(
                  guardian: g,
                  onEdit: () => Navigator.pushNamed(
                    context,
                    AppRoutes.addEditGuardian,
                    arguments: g,
                  ),
                  onDelete: () => _confirmDelete(g),
                ),
            ],
          );
        },
      ),
    );
  }
}
