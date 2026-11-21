import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/permission_helper.dart';
import '../../../providers/auth_profile_provider.dart';

/// Asks for every permission BEFORE an emergency happens, so nothing
/// pops up while the user is in danger. Also reachable from the home screen.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  PermissionSnapshot? _snap;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // User may come back from system settings.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final PermissionSnapshot snap = await PermissionHelper.snapshot();
    if (!mounted) return;
    setState(() => _snap = snap);
  }

  bool _coreReady(PermissionSnapshot s) =>
      (s.smsReady || !s.smsSupported) && s.locationReady;

  bool _anyPermanentlyDenied(PermissionSnapshot s) =>
      s.sms.isPermanentlyDenied ||
      s.location.isPermanentlyDenied ||
      s.phoneState.isPermanentlyDenied;

  Future<void> _allow() async {
    setState(() => _isRequesting = true);
    final PermissionSnapshot snap = await PermissionHelper.requestAll();
    if (!mounted) return;
    setState(() {
      _snap = snap;
      _isRequesting = false;
    });
    if (_coreReady(snap)) await _finish();
  }

  Future<void> _finish() async {
    final AuthProfileProvider profile = context.read<AuthProfileProvider>();
    await profile.markPermissionsOnboardingDone();
    if (!mounted) return;

    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.sosHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PermissionSnapshot? snap = _snap;
    final bool canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: canPop ? AppBar(title: const Text('Permissions')) : null,
      body: SafeArea(
        child: snap == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        if (!canPop) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Allow these once, so SOS works instantly',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        const Text(
                          'We ask now so nothing pops up while you are in '
                          'danger. Nothing is shared except your SOS alert.',
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _PermissionCard(
                          icon: Icons.sms_rounded,
                          title: 'SMS',
                          description:
                              'Sends the alert straight to your guardians, '
                              'even without internet.',
                          granted: snap.smsReady,
                          unavailable: !snap.smsSupported,
                        ),
                        _PermissionCard(
                          icon: Icons.location_on_rounded,
                          title: 'Location',
                          description:
                              'Adds your live position to the alert. '
                              'Keep device location (GPS) switched on.',
                          granted: snap.locationReady,
                          note: snap.location.isGranted &&
                                  !snap.locationServiceEnabled
                              ? 'Permission is allowed, but device location '
                                  'is switched off.'
                              : null,
                        ),
                        _PermissionCard(
                          icon: Icons.sim_card_rounded,
                          title: 'Phone and SIM (optional)',
                          description:
                              'Lets the app switch to your second SIM if the '
                              'first one cannot send.',
                          granted: snap.phoneStateReady,
                          unavailable: !PermissionHelper.isAndroid,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isRequesting
                                ? null
                                : (_coreReady(snap) ? _finish : _allow),
                            child: _isRequesting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _coreReady(snap)
                                        ? 'Continue'
                                        : 'Allow permissions',
                                  ),
                          ),
                        ),
                        if (_anyPermanentlyDenied(snap)) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: PermissionHelper.openSettings,
                              child: const Text('Open app settings'),
                            ),
                          ),
                        ],
                        if (!_coreReady(snap))
                          TextButton(
                            onPressed: _finish,
                            child: const Text('Skip for now'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    this.unavailable = false,
    this.note,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final bool unavailable;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final Color tint = granted ? AppColors.success : AppColors.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: granted ? AppColors.successSoft : AppColors.warningSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: tint, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (unavailable) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Not available on this device.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: tint,
            size: 26,
          ),
        ],
      ),
    );
  }
}
