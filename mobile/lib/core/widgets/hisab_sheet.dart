import '../l10n/text.dart';
import 'package:flutter/material.dart';

import 'hisab_icon.dart';
import '../theme/hisab_palette.dart';

/// The web's `.wizard` modal, shown as a bottom sheet that scrolls with the keyboard.
Future<T?> showHisabSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
      context: context,
      // Above the bottom bar, as the web's .modal-shade (z-index 50) covers .mobile-nav.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.hx.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), child: builder(context)),
      ),
    );

/// A sheet's header row: [title] (or [leading] then [title]) and the ✕ (`বন্ধ করুন`).
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.leading, this.onClose});
  final String title;
  final Widget? leading;

  /// Defaults to closing the sheet.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          ?leading,
          if (leading != null) const SizedBox(width: 8),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(
            tooltip: tr('core.028'),
            onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            icon: const HisabIcon('x', size: 22),
          ),
        ],
      );
}

/// The web's `.form-error` line.
class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => message.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(message,
              style: TextStyle(color: context.hx.destructive, fontSize: 14, fontWeight: FontWeight.w600)),
        );
}
