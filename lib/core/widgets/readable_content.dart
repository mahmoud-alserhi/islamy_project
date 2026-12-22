import 'package:flutter/material.dart';

/// Keeps single-column content readable on wide screens.
class ReadableContent extends StatelessWidget {
  const ReadableContent({super.key, required this.child, this.maxWidth = 680});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
