import 'package:flutter/material.dart';

import '../../services/api_constants.dart';

/// Corner ribbon ("DEV" / "STAGE") so a test build is never mistaken for the
/// real app. Production builds show nothing. Taps pass through the ribbon.
class EnvironmentBanner extends StatelessWidget {
  const EnvironmentBanner({super.key, required this.child, this.flavor});

  final Widget child;

  /// Defaults to the flavor the app was started with (main_*.dart).
  final ApiFlavor? flavor;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (flavor ?? ApiConstants.flavor) {
      ApiFlavor.dev => ('DEV', const Color(0xFFD32F2F)),
      ApiFlavor.stage => ('STAGE', const Color(0xFFEF6C00)),
      ApiFlavor.production => (null, null),
    };
    if (label == null) return child;

    return Banner(
      message: label,
      location: BannerLocation.topEnd,
      color: color!,
      textStyle: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        height: 1,
      ),
      child: child,
    );
  }
}
