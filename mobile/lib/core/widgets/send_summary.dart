import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';
import 'hisab_icon.dart';

/// One `.send-row` of a summary: a muted label on the left, the bold value on the
/// right (with an optional [leading] mark), a top border.
class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key, this.leading});

  final String label;
  final String value;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HisabColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground),
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 6)],
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The summary's big green amount (`.send-total`).
class SummaryTotal extends StatelessWidget {
  const SummaryTotal(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: HisabColors.primary),
      ),
    ),
  );
}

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
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: _buttonText.copyWith(fontSize: 17),
    ),
    onPressed: onPressed,
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Text('পরবর্তী'), SizedBox(width: 8), HisabIcon('arrow-right', size: 22)],
    ),
  );
}

/// `.send-save`: the summary's সেভ করুন button.
class SendSaveButton extends StatelessWidget {
  const SendSaveButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      backgroundColor: HisabColors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: _buttonText.copyWith(fontSize: 18),
    ),
    onPressed: onPressed,
    child: const Text('সেভ করুন'),
  );
}
