import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Settings every screen shares, wrapped around the navigator.
///
/// Times are always 24-hour: the app speaks Indonesian, and on a phone set to
/// 12-hour the time picker would otherwise reject its own "20.00".
///
/// Status bar icons are dark for the light pages; the cobalt headers override
/// this with light ones.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  final Widget child;

  static const _darkIcons = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _darkIcons,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child,
      ),
    );
  }
}
