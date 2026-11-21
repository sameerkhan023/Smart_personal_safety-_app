import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// One row in the "readiness" card: icon, title, status, and a state mark.
class SensorStatusTile extends StatelessWidget {
  const SensorStatusTile({
    super.key,
    required this.icon,
    required this.title,
    required this.status,
    required this.isOk,
    this.isChecking = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String status;
  final bool isOk;
  final bool isChecking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color tint = isChecking
        ? AppColors.textSecondary
        : (isOk ? AppColors.success : AppColors.warning);
    final Color tintSoft = isChecking
        ? AppColors.border
        : (isOk ? AppColors.successSoft : AppColors.warningSoft);

    return Semantics(
      excludeSemantics: true,
      button: onTap != null,
      label: '$title. $status',
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: tint, size: 24),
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
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 14,
                        color: isOk || isChecking
                            ? AppColors.textSecondary
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isChecking)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Icon(
                  isOk ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                  color: tint,
                  size: 26,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
