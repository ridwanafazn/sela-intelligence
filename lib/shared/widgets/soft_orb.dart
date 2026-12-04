import 'package:flutter/material.dart';

import 'sela_mark.dart';

/// Where a decorative orb used to sit, the brand mark now stands.
class SoftOrb extends StatelessWidget {
  const SoftOrb({super.key, required this.size, this.colors = const []});

  final double size;

  /// Unused: the mark is one flat colour.
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => SelaMark(size: size);
}
