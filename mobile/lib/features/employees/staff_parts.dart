import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/taka_field.dart' show FieldLabel;
import '../../core/widgets/tone_dot.dart';
import 'role_pick.dart' show AdminTag;
import '../../core/theme/hisab_palette.dart';

/// Secondary lines on staff cards.
TextStyle staffHint(BuildContext context) => TextStyle(fontSize: 15, color: context.hx.mutedForeground);
const staffValue = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
const _font = TextStyle(fontFamily: 'NotoSansBengali', fontFamilyFallback: ['HindSiliguri']);

/// A bordered card with an optional heading (`.loan-card`, `.profile-card`).
class StaffCard extends StatelessWidget {
  const StaffCard({super.key, this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.hx.card,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (title != null) Text(title!, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        child,
      ],
    ),
  );
}

/// `.stat-grid`: two columns of label (with an optional tone dot) over a value.
class StatTiles extends StatelessWidget {
  const StatTiles({super.key, required this.tiles});

  /// (tone or '', label, value).
  final List<(String, String, String)> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          for (final (tone, label, value) in tiles)
            SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    children: [
                      if (tone.isNotEmpty) ...[ToneDot(tone), const SizedBox(width: 6)],
                      Flexible(
                        child: Text(
                          label,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.hx.mutedForeground),
                        ),
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// `.profile-row`: icon, a starred label over its value or field, then its buttons.
class EditRow extends StatelessWidget {
  const EditRow({super.key, required this.icon, required this.label, required this.value, this.actions = const []});
  final String icon, label;
  final Widget value;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      HisabIcon(icon, size: 22, color: context.hx.primary),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [FieldLabel(label, weight: FontWeight.w700), value],
        ),
      ),
      const SizedBox(width: 6),
      ...actions,
    ],
  );
}

/// A small outlined button with an icon or a short word.
class SquareButton extends StatelessWidget {
  const SquareButton({super.key, this.tip, required this.onTap, required this.child});
  final String? tip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: context.hx.foreground,
        side: BorderSide(color: context.hx.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: _font.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      onPressed: onTap,
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: tip == null ? button : Tooltip(message: tip, child: button),
    );
  }
}

/// ✕ `বন্ধ করুন` next to an open field.
class FieldCloseButton extends StatelessWidget {
  const FieldCloseButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('core.028'),
    onPressed: onTap,
    icon: HisabIcon('x', size: 18, color: context.hx.mutedForeground),
  );
}

/// A staff card: the name, `phone · যোগ <stamp>`, and the four numbers in one compact block, each value
/// before its label; `এখনো কোনো কাজ নেই` when there is nothing yet (2026-12-29 design).
class StaffListCard extends StatelessWidget {
  const StaffListCard({super.key, required this.member, required this.digits, required this.onTap});
  final StaffMember member;
  final Digits digits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = member;
    return Material(
      color: context.hx.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: context.hx.brandSoft,
                  child: Text(m.name.isEmpty ? '?' : String.fromCharCodes(m.name.runes.take(1)).toUpperCase(),
                      style: TextStyle(color: context.hx.primary, fontWeight: FontWeight.w700, fontSize: 16)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                    Row(spacing: 6, children: [
                      Flexible(child: Text(m.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                      if (m.isAdmin) const AdminTag(),
                    ]),
                    Text(tr('staff.047', {'p': m.phone.isEmpty ? tr('khata.007') : m.phone, 'p2': formatDate(currentLang, m.createdAt, DateStyle.stamp)}), style: staffHint(context)),
                  ]),
                ),
                HisabIcon('chevron-right', size: 18, color: context.hx.mutedForeground),
              ]),
              if (m.txnCount == 0 && m.lendCount + m.borrowCount == 0 && m.cashInPaisa == 0 && m.cashOutPaisa == 0)
                Text(tr('staff.037'), style: staffHint(context))
              else
                Wrap(spacing: 14, runSpacing: 4, children: [
                  for (final (value, label) in [
                    (tr('staff.030', {'p': formatNumber(m.txnCount, digits)}), tr('reports.029')),
                    (taka(m.cashInPaisa, digits), tr('staff.026')),
                    (taka(m.cashOutPaisa, digits), tr('staff.027')),
                    (tr('staff.030', {'p': formatNumber(m.lendCount + m.borrowCount, digits)}), tr('home.010')),
                  ])
                    Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                      Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      Text(label, style: staffHint(context)),
                    ]),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
