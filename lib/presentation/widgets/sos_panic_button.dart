import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';

/// The main SOS button: big, high contrast, gentle pulse, screen-reader
/// friendly. The pulse is switched off when the system asks for reduced motion.
class SosPanicButton extends StatefulWidget {
  const SosPanicButton({
    super.key,
    required this.onPressed,
    this.size = 200,
    this.enabled = true,
  });

  final VoidCallback onPressed;
  final double size;
  final bool enabled;

  @override
  State<SosPanicButton> createState() => _SosPanicButtonState();
}

class _SosPanicButtonState extends State<SosPanicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _ring(double t) {
    return Opacity(
      opacity: (1 - t) * 0.30,
      child: Transform.scale(
        scale: 1.0 + 0.40 * t,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _button() {
    final double size = widget.size;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: Ink(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.enabled ? widget.onPressed : null,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                SizedBox(height: size * 0.02),
                Text(
                  'Tap for help',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: size * 0.08,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    final double box = widget.size * 1.45;

    return Semantics(
      excludeSemantics: true,
      button: true,
      enabled: widget.enabled,
      label: 'SOS emergency button',
      hint: 'Double tap to start an emergency alert. You will have '
          '${AppConstants.sosCountdownSeconds} seconds to cancel.',
      onTap: widget.enabled ? widget.onPressed : null,
      child: SizedBox(
        width: box,
        height: box,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                if (widget.enabled && !reduceMotion) _ring(_controller.value),
                if (widget.enabled && !reduceMotion)
                  _ring((_controller.value + 0.5) % 1.0),
                child!,
              ],
            );
          },
          child: _button(),
        ),
      ),
    );
  }
}
