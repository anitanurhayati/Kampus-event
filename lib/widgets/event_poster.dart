import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';

class EventPoster extends StatelessWidget {
  final String posterUrl;
  final String label;
  final int gradientIndex;
  final double? width;
  final double? height;
  final double borderRadius;
  final double fontSize;
  final String? category;
  final DateTime? eventDate;

  const EventPoster({
    super.key,
    required this.posterUrl,
    required this.label,
    this.gradientIndex = 0,
    this.width,
    this.height,
    this.borderRadius = 14,
    this.fontSize = 11,
    this.category,
    this.eventDate,
  });

  static const List<List<Color>> gradients = [
    [Color(0xFF4338CA), Color(0xFF7C3AED)], // Indigo - Violet
    [Color(0xFFF59E0B), Color(0xFFEA580C)], // Amber - Orange
    [Color(0xFF0D9488), Color(0xFF0284C7)], // Teal - Sky
    [Color(0xFFDB2777), Color(0xFFEA580C)], // Rose - Orange
  ];

  IconData _categoryIcon(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('workshop') || lower.contains('coding')) {
      return Icons.laptop_mac_outlined;
    }
    if (lower.contains('lomba')) {
      return Icons.emoji_events_outlined;
    }
    if (lower.contains('baksos')) {
      return Icons.volunteer_activism_outlined;
    }
    if (lower.contains('talkshow')) {
      return Icons.mic_none_outlined;
    }
    if (lower.contains('orientasi')) {
      return Icons.school_outlined;
    }
    return Icons.auto_awesome_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final palette = gradients[gradientIndex.abs() % gradients.length];

    Widget? imageWidget;
    if (posterUrl.startsWith('data:image/')) {
      try {
        final commaIdx = posterUrl.indexOf(',');
        if (commaIdx != -1) {
          final bytes = base64Decode(posterUrl.substring(commaIdx + 1));
          imageWidget = Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: width,
            height: height,
          );
        }
      } catch (_) {
        imageWidget = null;
      }
    } else if (posterUrl.startsWith('http://') ||
        posterUrl.startsWith('https://')) {
      imageWidget = Image.network(
        posterUrl,
        fit: BoxFit.cover,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?imageWidget,
            if (imageWidget == null) ...[
              Positioned(
                top: -18,
                right: -18,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Positioned(
                bottom: -24,
                left: -16,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  _categoryIcon(category ?? label),
                  size: fontSize * 1.9,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
            ],
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(
                      alpha: imageWidget != null ? 0.62 : 0.24,
                    ),
                  ],
                ),
              ),
            ),
            if (eventDate != null)
              Positioned(
                top: 7,
                left: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${eventDate!.day}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        AppFormatters.monthShort(eventDate!.month).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (label.isNotEmpty)
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
