import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../money.dart';
import '../theme/hisab_colors.dart';
import 'taka_field.dart';

/// `.send-card`: a white rounded box with a border.
class SendCard extends StatelessWidget {
  const SendCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HisabColors.card,
      border: Border.all(color: HisabColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: children),
  );
}

/// A `.send-block` input: label with `*`, then an underlined bold field.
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
  });

  /// Put on the TextField itself (tests read its controller).
  final Key fieldKey;
  final String label, hint;
  final TextEditingController controller;
  final int? max;
  final TextInputType? keyboard;
  final List<TextInputFormatter> formatters;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label),
      TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: [...formatters, if (max != null) LengthLimitingTextInputFormatter(max)],
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          hintText: hint,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: const UnderlineInputBorder(borderSide: BorderSide(color: HisabColors.border)),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: HisabColors.border)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: HisabColors.primary)),
        ),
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
