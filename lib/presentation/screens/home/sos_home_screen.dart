import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/permission_helper.dart';
import '../../../providers/auth_profile_provider.dart';
import '../../../providers/guardian_provider.dart';
import '../../../providers/sos_provider.dart';
import '../../widgets/accessible_action_button.dart';
import '../../widgets/sensor_status_tile.dart';
import '../../widgets/sos_panic_button.dart';

class SosHomeScreen extends StatefulWidget {
  const SosHomeScreen({super.key});

  @override
  State<SosHomeScreen> createState() => _SosHomeScreenState();
}

class _SosHomeScreenState extends State<SosHomeScreen>
    with WidgetsBindingObserver {
  PermissionSnapshot? _permissions;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      context.read<GuardianProvider>().loadGuardians();
      _refreshPermissions();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    final PermissionSnapshot snap = await PermissionHelper.snapshot();
    if (!mounted) return;
    setState(() => _permissions = snap);
  }

  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted) _refreshPermissions();
  }

  void _onSosPressed() {
    final GuardianProvider guardians = context.read<GuardianProvider>();
    final SosProvider sos = context.read<SosProvider>();
    final String name = context.read<AuthProfileProvider>().displayName;

    if (guardians.guardians.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one guardian first.'),
        ),
      );
      _open(AppRoutes.guardiansList);
      return;
    }

    final bool started = sos.startCountdown(
      guardians: guardians.guardians,
      userName: name,
    );
    if (started) {
      Navigator.pushNamed(context, AppRoutes.activeEmergency);
    }
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature is coming in the next update.')),
    );
  }

  String _smsStatus(PermissionSnapshot p) {
    if (!p.smsSupported) return 'Not available on this device';
    if (p.sms.isGranted) return 'Ready to send directly';
    return 'Permission needed';
  }

  String _locationStatus(PermissionSnapshot p) {
    if (!p.location.isGranted) return 'Permission needed';
    if (!p.locationServiceEnabled) return 'Turn on device location (GPS)';
    return 'GPS ready';
  }

  @override
  Widget build(BuildContext context) {
    final GuardianProvider guardianProvider = context.watch<GuardianProvider>();
    final String name = context.watch<AuthProfileProvider>().displayName;
    final PermissionSnapshot? perm = _permissions;

    final int guardianCount = guardianProvider.guardians.length;
    final bool ready = guardianCount > 0 &&
        perm != null &&
        (perm.smsReady) &&
        perm.locationReady;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _buildHeader(name, ready, perm == null),
            const SizedBox(height: 20),
            if (guardianProvider.hasLoaded && guardianCount == 0) ...[
              _buildNoGuardianBanner(),
              const SizedBox(height: 8),
            ],
            Center(child: SosPanicButton(onPressed: _onSosPressed)),
            const Text(
              'Tap SOS to alert your guardians',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'You get ${AppConstants.sosCountdownSeconds} seconds to cancel '
              'before anything is sent.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Readiness check',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SensorStatusTile(
                    icon: Icons.shield_rounded,
                    title: 'Guardians',
                    status: guardianCount == 0
                        ? 'None added yet'
                        : '$guardianCount saved',
                    isOk: guardianCount > 0,
                    onTap: () => _open(AppRoutes.guardiansList),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  SensorStatusTile(
                    icon: Icons.sms_rounded,
                    title: 'SMS alerts',
                    status: perm == null ? 'Checking...' : _smsStatus(perm),
                    isOk: perm?.smsReady ?? false,
                    isChecking: perm == null,
                    onTap: () => _open(AppRoutes.permissions),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  SensorStatusTile(
                    icon: Icons.location_on_rounded,
                    title: 'Live location',
                    status:
                        perm == null ? 'Checking...' : _locationStatus(perm),
                    isOk: perm?.locationReady ?? false,
                    isChecking: perm == null,
                    onTap: () => _open(AppRoutes.permissions),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Quick access',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AccessibleActionButton(
                    icon: Icons.group_rounded,
                    label: 'Guardians',
                    onTap: () => _open(AppRoutes.guardiansList),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AccessibleActionButton(
                    icon: Icons.person_rounded,
                    label: 'My profile',
                    onTap: () => _open(
                      AppRoutes.profileSetup,
                      arguments: {'isEdit': true},
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AccessibleActionButton(
                    icon: Icons.local_phone_rounded,
                    label: 'Helplines',
                    badge: 'Soon',
                    enabled: false,
                    onTap: () => _comingSoon('Helplines'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AccessibleActionButton(
                    icon: Icons.folder_special_rounded,
                    label: 'Evidence vault',
                    badge: 'Soon',
                    enabled: false,
                    onTap: () => _comingSoon('Evidence vault'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String name, bool ready, bool checking) {
    final Color tint = ready ? AppColors.success : AppColors.warning;
    final Color soft = ready ? AppColors.successSoft : AppColors.warningSoft;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (!checking)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ready
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        size: 18,
                        color: tint,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ready ? 'Protection is ready' : 'Setup needed',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: tint,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Edit profile',
          iconSize: 26,
          onPressed: () =>
              _open(AppRoutes.profileSetup, arguments: {'isEdit': true}),
          icon: const Icon(Icons.person_outline_rounded),
        ),
      ],
    );
  }

  Widget _buildNoGuardianBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.warning),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Add at least one guardian so your SOS alert has someone to reach.',
              style: TextStyle(
                fontSize: 15,
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => _open(AppRoutes.addEditGuardian),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
