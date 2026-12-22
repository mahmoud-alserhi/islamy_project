import 'package:flutter/material.dart';

/// A disclosure indicator points toward the next screen in either layout direction.
class AppDisclosureIndicator extends StatelessWidget {
  const AppDisclosureIndicator({super.key, this.color, this.size = 20});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(
      isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
      color: color ??
          Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: .6),
      size: size,
    );
  }
}
