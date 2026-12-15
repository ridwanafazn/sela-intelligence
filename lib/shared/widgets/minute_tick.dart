import 'dart:async';

import 'package:flutter/widgets.dart';

/// Rebuilds its child as time passes, for counts that show minutes.
class MinuteTick extends StatefulWidget {
  const MinuteTick({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<MinuteTick> createState() => _MinuteTickState();
}

class _MinuteTickState extends State<MinuteTick> {
  late final Timer _timer = Timer.periodic(
    const Duration(seconds: 20),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, DateTime.now().toUtc());
}
