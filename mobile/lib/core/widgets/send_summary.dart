import '../l10n/text.dart';
import 'package:flutter/material.dart';

import 'hisab_icon.dart';

const _buttonText = TextStyle(
  fontFamily: 'NotoSansBengali',
  fontFamilyFallback: ['HindSiliguri'],
  fontWeight: FontWeight.w700,
);

/// `.send-next`: the full-width পরবর্তী → button under a form.
class SendNextButton extends StatelessWidget {
  const SendNextButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: _buttonText.copyWith(fontSize: 17),
    ),
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Text(tr('core.033')), const SizedBox(width: 8), const HisabIcon('arrow-right', size: 22)],
    ),
  );
}
