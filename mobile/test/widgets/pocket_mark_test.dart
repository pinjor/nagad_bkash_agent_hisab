import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/pockets.dart';
import 'package:hisab360/core/widgets/pocket_mark.dart';

void main() {
  test('every pocket has an exported SVG; unknown ids use cash', () {
    for (final p in seedPockets) {
      final path = PocketMark.assetFor(p.id);
      expect(File(path).readAsStringSync().startsWith('<svg'), isTrue, reason: path);
    }
    expect(PocketMark.assetFor('WHAT'), 'assets/pockets/cash.svg');
    expect(PocketMark.assetFor('FLEXI'), PocketMark.assetFor('MOBILE').replaceAll('mobile', 'flexi'));
  });

  testWidgets('renders an SVG inside a square of the given size', (t) async {
    await t.pumpWidget(const MaterialApp(home: Center(child: PocketMark(pocketId: 'NAGAD', size: 40))));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(t.getSize(find.byType(PocketMark)), const Size(40, 40));
  });
}
