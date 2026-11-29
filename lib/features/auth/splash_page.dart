import 'package:flutter/material.dart';

import '../../widgets/nord.dart';

/// Seamless cold-start surface while auth bootstrap finishes.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Opacity(
          opacity: 0.7,
          child: NordEqualizer(width: 70, height: 28),
        ),
      ),
    );
  }
}
