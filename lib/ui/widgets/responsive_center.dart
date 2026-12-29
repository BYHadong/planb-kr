// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Centers scrollable content with a readable max width on unfolded foldables,
/// tablets, and wide desktop/web viewports without expanding loose heights.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = kDefaultMaxWidth,
  });

  static const double kDefaultMaxWidth = 760.0;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
