import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';

/// "Saved" confirmation, as the web's SavedPopup.tsx: closes itself after 2400 ms,
/// on ঠিক আছে, or on a tap outside.
Future<void> showSavedPopup(BuildContext context, {required String title, required String detail}) {
  return showDialog<void>(
    context: context,
    barrierColor: HisabColors.overlay,
    barrierLabel: title,
    builder: (_) => _SavedPopup(title: title, detail: detail),
  );
}

class _SavedPopup extends StatefulWidget {
  const _SavedPopup({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  State<_SavedPopup> createState() => _SavedPopupState();
}

class _SavedPopupState extends State<_SavedPopup> {
  Timer? _timer;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _close);
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    _timer?.cancel();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: HisabColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(HisabColors.radius)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: HisabColors.primary, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: HisabColors.primaryForeground, size: 32),
            ),
            const SizedBox(height: 12),
            Text(widget.title,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(widget.detail,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: HisabColors.mutedForeground)),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _close, child: const Text('ঠিক আছে'))),
          ],
        ),
      ),
    );
  }
}
