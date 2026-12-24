import 'package:flutter/material.dart';

import '../../core/theme/hisab_colors.dart';

/// Stand-in for a screen that Plan 3 builds.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Center(
        child: Text(title, style: const TextStyle(fontSize: 20, color: HisabColors.mutedForeground)),
      );
}
