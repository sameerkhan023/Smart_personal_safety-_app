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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Emergency red used only for the SOS glow. If AppColors has a danger/emergency
  // color, replace this with it.
  static const Color _sosRed = Color(0xFFE5383B);

  PermissionSnapshot? _permissions;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    Future.microtask(() {
      if (!mounted) return;
      context.read<GuardianProvider>().loadGuardians();
      _refreshPermissions();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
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

  Future<void> _onRefresh() async {
    final GuardianProvider guardians = context.read<GuardianProvider>();
    await guardians.loadGuardians();
    await _refreshPermissions();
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

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final GuardianProvider guardianProvider = context.watch<GuardianProvider>();
    final String name = context.watch<AuthProfileProvider>().displayName;
    final PermissionSnapshot? perm = _permissions;

    final int guardianCount = guardianProvider.guardians.length;
    final bool guardiansOk = guardianCount > 0;
    final bool smsOk = perm?.smsReady ?? false;
    final bool locationOk = perm?.locationReady ?? false;
    final bool ready = guardiansOk && smsOk && locationOk;
    final bool checking = perm == null;
    final int readyCount =
        (guardiansOk ? 1 : 0) + (smsOk ? 1 : 0) + (locationOk ? 1 : 0);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              _buildHeader(name),
              const SizedBox(height: 18),
              _buildStatusCard(
                ready: ready,
                checking: checking,
                readyCount: readyCount,
              ),
              if (guardianProvider.hasLoaded && guardianCount == 0) ...[
                const SizedBox(height: 12),
                _buildNoGuardianBanner(),
              ],
              const SizedBox(height: 20),
              _buildSosCard(),
              const SizedBox(height: 28),
              _sectionTitle(
                'Readiness check',
                trailing: checking ? null : '$readyCount of 3 ready',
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
                      isOk: guardiansOk,
                      onTap: () => _open(AppRoutes.guardiansList),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    SensorStatusTile(
                      icon: Icons.sms_rounded,
                      title: 'SMS alerts',
                      status: perm == null ? 'Checking...' : _smsStatus(perm),
                      isOk: smsOk,
                      isChecking: checking,
                      onTap: () => _open(AppRoutes.permissions),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    SensorStatusTile(
                      icon: Icons.location_on_rounded,
                      title: 'Live location',
                      status: perm == null
                          ? 'Checking...'
                          : _locationStatus(perm),
                      isOk: locationOk,
                      isChecking: checking,
                      onTap: () => _open(AppRoutes.permissions),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _sectionTitle('Quick access'),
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
              const SizedBox(height: 24),
              _buildPrivacyNote(),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------------

  Widget _buildHeader(String name) {
    final String initial =
    name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                name.trim().isEmpty ? 'Welcome' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Edit profile',
          child: Tooltip(
            message: 'Edit profile',
            child: Material(
              color: AppColors.surface,
              shape: CircleBorder(
                side: BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () =>
                    _open(AppRoutes.profileSetup, arguments: {'isEdit': true}),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Protection status card
  // ---------------------------------------------------------------------------

  Widget _buildStatusCard({
    required bool ready,
    required bool checking,
    required int readyCount,
  }) {
    final Color tint = checking
        ? AppColors.textSecondary
        : (ready ? AppColors.success : AppColors.warning);
    final Color soft = checking
        ? AppColors.surface
        : (ready ? AppColors.successSoft : AppColors.warningSoft);

    final String title = checking
        ? 'Checking your setup'
        : (ready ? 'Protection is ready' : 'Setup needed');
    final String subtitle = checking
        ? 'This only takes a moment.'
        : (ready
        ? 'Guardians, SMS and location are all set.'
        : 'Finish ${3 - readyCount} more '
        '${3 - readyCount == 1 ? 'step' : 'steps'} so SOS can reach '
        'your guardians.');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: checking
                    ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: tint,
                  ),
                )
                    : Icon(
                  ready
                      ? Icons.verified_user_rounded
                      : Icons.info_outline_rounded,
                  color: tint,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        color: tint.withAlpha(220),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!checking) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: readyCount / 3,
                minHeight: 6,
                color: tint,
                backgroundColor: tint.withAlpha(36),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SOS card (the one element that gets the visual emphasis)
  // ---------------------------------------------------------------------------

  Widget _buildSosCard() {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: _sosRed.withAlpha(22),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (reduceMotion)
                  _ring(256, 14)
                else
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) {
                      final double t = Curves.easeInOut.transform(_pulse.value);
                      return _ring(256 * (0.92 + 0.08 * t), 10 + (8 * (1 - t)));
                    },
                  ),
                _ring(220, 24),
                SosPanicButton(onPressed: _onSosPressed),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap SOS to alert your guardians',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withAlpha(18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${AppConstants.sosCountdownSeconds} seconds to cancel '
                        'before anything is sent',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _sosRed.withAlpha(alpha.round().clamp(0, 255)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared pieces
  // ---------------------------------------------------------------------------

  Widget _sectionTitle(String title, {String? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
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

  Widget _buildPrivacyNote() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded,
            size: 16, color: AppColors.textSecondary),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            'Alerts go only to the guardians you choose.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}