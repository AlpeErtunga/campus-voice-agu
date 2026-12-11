import 'package:flutter/material.dart';

/// Constrains screen content to a comfortable 600px max width on Web/Desktop
/// while filling the available width on mobile devices.
class ResponsiveBody extends StatelessWidget {
  final Widget child;

  const ResponsiveBody({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    );
  }
}
