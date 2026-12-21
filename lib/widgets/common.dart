import 'package:flutter/material.dart';

import '../app_theme.dart';

class PageHeading extends StatelessWidget {
  const PageHeading({
    required this.title,
    required this.subtitle,
    this.eyebrow = 'ESPACE D’EXPLORATION',
    super.key,
  });

  final String title;
  final String subtitle;
  final String eyebrow;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              color: AirColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.7,
            ),
          ),
          const SizedBox(height: 10),
          Text('$title.', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
        ],
      );
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(22),
    super.key,
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(padding: padding, child: child),
      );
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    required this.title,
    required this.message,
    required this.success,
    super.key,
  });
  final String title;
  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AirColors.success : AirColors.error;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        border: Border.all(color: color.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            success ? Icons.check_circle_outline : Icons.info_outline,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(message, style: TextStyle(color: color, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SoftInfo extends StatelessWidget {
  const SoftInfo({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AirColors.sky,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFD9E8FA)),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Color(0xFF58769D), height: 1.55),
          child: child,
        ),
      );
}
