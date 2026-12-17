import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

enum BadgeTone {
  neutral,
  primary,
  success,
  warning,
  danger,
}

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final EdgeInsetsGeometry padding;
  final IconData? icon;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.icon,
    this.showDot = false,
  });

  factory StatusBadge.forStatus(String status, {bool showDot = true}) {
    final lower = status.toLowerCase();
    if (lower.contains('berhasil') ||
        lower.contains('disetujui') ||
        lower.contains('gratis') ||
        lower == 'aktif') {
      return StatusBadge(
        label: status,
        tone: BadgeTone.success,
        showDot: showDot,
      );
    }
    if (lower.contains('menunggu') || lower.startsWith('rp')) {
      return StatusBadge(
        label: status,
        tone: BadgeTone.warning,
        showDot: showDot && !lower.startsWith('rp'),
      );
    }
    if (lower.contains('ditolak') ||
        lower.contains('nonaktif') ||
        lower.contains('dibatalkan')) {
      return StatusBadge(
        label: status,
        tone: BadgeTone.danger,
        showDot: showDot,
      );
    }
    if (lower.contains('selesai')) {
      return StatusBadge(
        label: status,
        tone: BadgeTone.neutral,
        showDot: showDot,
      );
    }
    return StatusBadge(
      label: status,
      tone: BadgeTone.primary,
      showDot: showDot,
    );
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      BadgeTone.success => (AppColors.successLight, AppColors.success),
      BadgeTone.warning => (AppColors.accentLight, const Color(0xFFB45309)),
      BadgeTone.danger => (AppColors.dangerLight, AppColors.danger),
      BadgeTone.primary => (AppColors.primaryLight, AppColors.primary),
      BadgeTone.neutral => (AppColors.neutralLight, AppColors.textSecondary),
    };

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: fg),
            const SizedBox(width: 4),
          ] else if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
