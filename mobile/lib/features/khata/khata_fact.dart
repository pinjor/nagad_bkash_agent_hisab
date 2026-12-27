import 'package:flutter/material.dart';

import '../../core/theme/hisab_colors.dart';

/// `.khata-fact` / `.khata-story li`: label (with an optional [note] under it) and value,
/// then an optional [trailing] (the owner's ফেরত মুছুন).
class KhataFact extends StatelessWidget {
  const KhataFact(this.label, this.value, {super.key, this.leading, this.note, this.trailing});
  final String label, value;
  final Widget? leading, trailing;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final story = note != null;
    return Container(
      constraints: BoxConstraints(minHeight: story ? 52 : 44),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HisabColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  label,
                  style: story
                      ? const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)
                      : const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground),
                ),
                if (story)
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HisabColors.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 4)],
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
