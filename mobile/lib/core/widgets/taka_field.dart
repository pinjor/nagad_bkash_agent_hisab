import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';

/// The web's `.send-amount`: a muted label with a red `*`, then a big centred `৳`
/// and the typed amount (grey `0` while empty), on a decimal keyboard. A tap anywhere
/// on the figure focuses the amount, as the web's `<label class="send-figure">` does.
class TakaField extends StatefulWidget {
  const TakaField({super.key, required this.controller, this.label = 'টাকার পরিমাণ', this.fieldKey});

  final TextEditingController controller;
  final String label;

  /// Key put on the inner TextField (tests find the field by it).
  final Key? fieldKey;

  @override
  State<TakaField> createState() => _TakaFieldState();
}

class _TakaFieldState extends State<TakaField> {
  static const _empty = Color(0xFFC3CCC7);
  static const _filled = Color(0xFF13201A);
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(widget.label, weight: FontWeight.w500),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            final colour = value.text.isEmpty ? _empty : _filled;
            final style = TextStyle(fontSize: 56, fontWeight: FontWeight.w700, height: 1, color: colour);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.requestFocus,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 96),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('৳', style: style),
                    Flexible(
                      child: IntrinsicWidth(
                        child: TextField(
                          key: widget.fieldKey,
                          controller: widget.controller,
                          focusNode: _focus,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: style,
                          cursorColor: HisabColors.primary,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: '0',
                            hintStyle: style.copyWith(color: _empty),
                            semanticCounterText: '',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A form label with the web's red required mark (`<p>…<i class="need">*</i></p>`).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.weight = FontWeight.w600, this.need = true});
  final String text;
  final FontWeight weight;

  /// false: an optional field, no `*`.
  final bool need;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 15, fontWeight: weight, color: HisabColors.mutedForeground);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: Text(text, style: style)),
        if (need)
          ExcludeSemantics(
            child: Text('*', style: style.copyWith(color: HisabColors.destructive)),
          ),
      ],
    );
  }
}
