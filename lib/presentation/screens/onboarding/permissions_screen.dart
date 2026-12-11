import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/permission_helper.dart';
import '../../../providers/auth_profile_provider.dart';
import '../../widgets/auth_widgets.dart';

/// Permissions screen matching the SOS onboarding layout.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  PermissionSnapshot? _snap;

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
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final PermissionSnapshot snap = await PermissionHelper.snapshot();
    if (!mounted) return;
    setState(() => _snap = snap);
  }

  Future<void> _requestSingle(Permission permission) async {
    final PermissionSnapshot snap =
        await PermissionHelper.requestSingle(permission);
    if (!mounted) return;
    setState(() => _snap = snap);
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
      backgroundColor: AuthColors.bg,
      body: SafeArea(
        child: snap == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      children: [
                        if (canPop)
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: AuthBackButton(),
                          ),
                        SizedBox(height: canPop ? 16 : 8),
                        const Text(
                          'Allow what SOS needs',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: AuthColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Each permission is used only during an emergency.',
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            color: AuthColors.ink2,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: AuthColors.line, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              _buildPermissionTile(
                                icon: Icons.location_on_outlined,
                                title: 'Location',
                                subtitle: 'Keeps live location updating',
                                isGranted: snap.location.isGranted,
                                permission: Permission.location,
                              ),
                              const Divider(height: 1, color: AuthColors.line),
                              _buildPermissionTile(
                                icon: Icons.chat_bubble_outline_rounded,
                                title: 'SMS',
                                subtitle: 'Sends alerts without internet',
                                isGranted: snap.sms.isGranted,
                                permission: Permission.sms,
                              ),
                              const Divider(height: 1, color: AuthColors.line),
                              _buildPermissionTile(
                                icon: Icons.notifications_none_rounded,
                                title: 'Notifications',
                                subtitle: 'Shows alert status',
                                isGranted: snap.notification.isGranted,
                                permission: Permission.notification,
                              ),
                              const Divider(height: 1, color: AuthColors.line),
                              _buildPermissionTile(
                                icon: Icons.mic_none_rounded,
                                title: 'Microphone',
                                subtitle: 'Records audio evidence',
                                isGranted: snap.microphone.isGranted,
                                permission: Permission.microphone,
                              ),
                              const Divider(height: 1, color: AuthColors.line),
                              _buildPermissionTile(
                                icon: Icons.camera_alt_outlined,
                                title: 'Camera',
                                subtitle: 'Captures photo and video',
                                isGranted: snap.camera.isGranted,
                                permission: Permission.camera,
                              ),
                              const Divider(height: 1, color: AuthColors.line),
                              _buildPermissionTile(
                                icon: Icons.battery_saver_rounded,
                                title: 'Battery',
                                subtitle:
                                    'Lets protection run when app is closed',
                                isGranted: snap.battery.isGranted,
                                permission:
                                    Permission.ignoreBatteryOptimizations,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      children: [
                        AuthPrimaryButton(
                          label: 'Continue',
                          onPressed: _finish,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            foregroundColor: AuthColors.ink2,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            minimumSize: const Size(44, 44),
                          ),
                          child: const Text(
                            'Skip for now',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AuthColors.ink2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isGranted,
    required Permission permission,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isGranted ? const Color(0xFFE8F5E9) : const Color(0xFFF1F3F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 22,
              color: isGranted ? const Color(0xFF2E7D32) : AuthColors.ink,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AuthColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (isGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE5F7ED),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Color(0xFF1B7F3B),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Allowed',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B7F3B),
                    ),
                  ),
                ],
              ),
            )
          else
            Material(
              color: AuthColors.ink,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _requestSingle(permission),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  child: Text(
                    'Allow',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
