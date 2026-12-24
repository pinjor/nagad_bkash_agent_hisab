import 'package:flutter/material.dart';

import '../ui/tokens.dart';
import 'hisab_icon.dart';

/// "Saved" confirmation (redesign, ADR-0012): a short floating toast with the title and
/// the detail line instead of the web's ঠিক আছে popup. Resolves when it has gone.
Future<void> showSavedPopup(BuildContext context, {required String title, required String detail}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  final bar = messenger.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    duration: const Duration(milliseconds: 2400),
    backgroundColor: Hx.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    margin: const EdgeInsets.fromLTRB(Hx.s4, 0, Hx.s4, Hx.s3),
    content: Row(children: [
      Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: Hx.moneyIn, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: const HisabIcon('check', size: 18, color: Colors.white),
      ),
      const SizedBox(width: Hx.s3),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          if (detail.isNotEmpty)
            Text(detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFC9D4CE), fontSize: 13.5)),
        ]),
      ),
    ]),
  ));
  await bar.closed;
}
