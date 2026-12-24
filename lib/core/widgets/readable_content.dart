import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Keeps single-column content readable on wide screens.
class ReadableContent extends StatelessWidget {
  const ReadableContent({super.key, required this.child, this.maxWidth = 680});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        left: false,
        right: false,
        // Android 15 draws apps behind the navigation buttons. iPhone content
        // is meant to scroll under the home indicator.
        bottom: defaultTargetPlatform == TargetPlatform.android,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      );
}
