import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/phone_helper.dart';
import '../../../data/models/emergency_alert_model.dart';
import '../../../providers/sos_provider.dart';
import '../../../services/communication/helpline_call_service.dart';
import '../../../services/communication/sms_service.dart';

/// Shows the whole SOS: countdown (cancel), sending, and the real result
/// per guardian with retry / manual fallback options.
class ActiveEmergencyScreen extends StatelessWidget {
  const ActiveEmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SosProvider sos = context.watch<SosProvider>();
    final bool canLeave =
        sos.phase == SosPhase.finished || sos.phase == SosPhase.idle;

    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          sos.reset();
          return;
        }
        if (sos.phase == SosPhase.countdown) {
          sos.cancel();
          Navigator.of(context).pop();
        } else if (sos.phase == SosPhase.sending) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Your alert is being sent. Please wait.')),
          );
        }
      },
      child: Scaffold(
        backgroundColor: sos.phase == SosPhase.countdown
            ? AppColors.primary
            : AppColors.background,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (sos.phase) {
              SosPhase.countdown =>
                _CountdownView(key: const ValueKey('countdown'), sos: sos),
              SosPhase.sending => _SendingView(
                  key: const ValueKey('sending'),
                  message: sos.stepMessage,
                ),
              SosPhase.finished =>
                _ResultView(key: const ValueKey('finished'), sos: sos),
              SosPhase.idle => const SizedBox.shrink(key: ValueKey('idle')),
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- countdown

class _CountdownView extends StatelessWidget {
  const _CountdownView({super.key, required this.sos});

  final SosProvider sos;

  @override
  Widget build(BuildContext context) {
    final double progress = sos.totalSeconds <= 0
        ? 0
        : sos.remainingSeconds / sos.totalSeconds;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(height: 16),
                Column(
                  children: [
                    const Text(
                      'Sending your emergency alert in',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      liveRegion: true,
                      label: '${sos.remainingSeconds} seconds left to cancel',
                      child: SizedBox(
                        width: 200,
                        height: 200,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 200,
                              height: 200,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: progress),
                                duration: const Duration(milliseconds: 900),
                                builder: (context, value, _) {
                                  return CircularProgressIndicator(
                                    value: value,
                                    strokeWidth: 12,
                                    color: Colors.white,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.25),
                                  );
                                },
                              ),
                            ),
                            Text(
                              '${sos.remainingSeconds}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 84,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Your guardians will get an SMS with your location. '
                      'Pressed by mistake? Cancel now.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 72,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () {
                          sos.cancel();
                          Navigator.of(context).pop();
                        },
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                      ),
                      onPressed: sos.sendNow,
                      child: const Text('Send now'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ sending

class _SendingView extends StatelessWidget {
  const _SendingView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(strokeWidth: 6),
            ),
            const SizedBox(height: 28),
            const Text(
              'Sending your alert',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- result

class _ResultView extends StatelessWidget {
  const _ResultView({super.key, required this.sos});

  final SosProvider sos;

  String _locationText(SosOutcome o) {
    switch (o.locationQuality) {
      case LocationQuality.exact:
        final double? acc = o.accuracyMeters;
        return acc == null
            ? 'Live location shared with your guardians.'
            : 'Live location shared (accuracy about ${acc.round()} m).';
      case LocationQuality.lastKnown:
        return o.refiningLocation
            ? 'Last known location shared. Looking for a more accurate fix...'
            : 'Last known location shared (live GPS was not available).';
      case LocationQuality.unavailable:
        return o.refiningLocation
            ? 'No location yet. Looking for GPS...'
            : 'Location was not available. Guardians were asked to call you.';
    }
  }

  Future<void> _openSmsApp(BuildContext context, SosOutcome o) async {
    final List<String> phones = o.results
        .where((r) => !r.success)
        .map((r) => PhoneHelper.normalize(r.guardian.phoneNumber))
        .where((p) => p.isNotEmpty)
        .toList();

    final bool ok = await SmsService().openSmsComposer(
      phones: phones,
      message: sos.buildFallbackMessage(),
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the SMS app.')),
      );
    }
  }

  Future<void> _callGuardian(BuildContext context, SosOutcome o) async {
    final GuardianSendResult target = o.results.firstWhere(
      (r) => !r.success,
      orElse: () => o.results.first,
    );
    final bool ok = await HelplineCallService()
        .dial(PhoneHelper.normalize(target.guardian.phoneNumber));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final SosOutcome? o = sos.outcome;
    if (o == null) return const SizedBox.shrink();

    final Color tint;
    final Color soft;
    final IconData icon;
    final String title;
    if (o.allSent) {
      tint = AppColors.success;
      soft = AppColors.successSoft;
      icon = Icons.check_circle_rounded;
      title = o.results.length == 1
          ? 'Alert sent to your guardian'
          : 'Alert sent to all ${o.results.length} guardians';
    } else if (o.anySent) {
      tint = AppColors.warning;
      soft = AppColors.warningSoft;
      icon = Icons.warning_amber_rounded;
      title = 'Sent to ${o.sentCount} of ${o.results.length} guardians';
    } else {
      tint = AppColors.primary;
      soft = AppColors.primarySoft;
      icon = Icons.error_rounded;
      title = 'Your alert could not be sent';
    }

    final String time = TimeOfDay.fromDateTime(o.time).format(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: tint, size: 40),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              title,
                              style: TextStyle(
                                color: tint,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'At $time',
                            style: TextStyle(
                              color: tint,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _locationText(o),
                            style: const TextStyle(fontSize: 15, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                    if (o.refiningLocation) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(minHeight: 4),
                    ],
                    if (o.followUpSent) ...[
                      const SizedBox(height: 10),
                      const Row(
                        children: [
                          Icon(
                            Icons.my_location_rounded,
                            color: AppColors.success,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'An updated, more accurate location was sent.',
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Guardians',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final GuardianSendResult r in o.results) _ResultRow(result: r),
              const SizedBox(height: 4),
              const Text(
                '"Sent" means your phone handed the SMS to the network. '
                'Delivery depends on your guardian\'s signal.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              if (o.hasFailures) ...[
                const SizedBox(height: 20),
                if (o.needsSmsPermission) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: sos.isRetrying ? null : sos.requestSmsAndRetry,
                      icon: const Icon(Icons.sms_rounded),
                      label: const Text('Allow SMS and send'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: sos.isRetrying ? null : sos.retryFailed,
                    icon: sos.isRetrying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: Text(sos.isRetrying ? 'Retrying...' : 'Retry failed'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openSmsApp(context, o),
                    icon: const Icon(Icons.message_rounded),
                    label: const Text('Send with my SMS app'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _callGuardian(context, o),
                    icon: const Icon(Icons.call_rounded),
                    label: const Text('Call a guardian'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                sos.reset();
                Navigator.of(context).pop();
              },
              child: const Text('Done'),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.result});

  final GuardianSendResult result;

  @override
  Widget build(BuildContext context) {
    final bool ok = result.success;
    final Color tint = ok ? AppColors.success : AppColors.primary;

    String status = ok ? 'Sent' : result.errorText;
    if (ok && result.simSlot != null) status = 'Sent (SIM ${result.simSlot})';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: tint,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.guardian.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 14,
                    color: tint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
