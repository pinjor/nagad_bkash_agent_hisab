import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../money.dart';
import '../theme/hisab_colors.dart';
import 'taka_field.dart';

/// A form surface: white, rounded, no border (redesign, ADR-0012).
class SendCard extends StatelessWidget {
  const SendCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(16),
    decoration: const BoxDecoration(color: HisabColors.card, borderRadius: BorderRadius.all(Radius.circular(16))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: children),
  );
}

/// A labelled input: label with `*`, then a filled field.
class SendInput extends StatelessWidget {
  const SendInput({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    this.max,
    this.keyboard,
    this.formatters = const [],
    this.need = true,
  });

  /// Put on the TextField itself (tests read its controller).
  final Key fieldKey;
  final String label, hint;
  final TextEditingController controller;
  final int? max;
  final TextInputType? keyboard;
  final List<TextInputFormatter> formatters;

  /// false: an optional field (no `*`).
  final bool need;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label, need: need),
      const SizedBox(height: 6),
      TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: [...formatters, if (max != null) LengthLimitingTextInputFormatter(max)],
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}

/// Keeps only a phone's digits (Bangla digits become ASCII), at most 11 (web `phoneDigits` onChange).
const phoneDigitsFormatter = TextInputFormatter.withFunction(_onlyPhoneDigits);

TextEditingValue _onlyPhoneDigits(TextEditingValue old, TextEditingValue next) {
  final text = phoneDigits(next.text);
  return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
}
