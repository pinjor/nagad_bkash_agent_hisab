import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// The compact কর্মচারী list (2026-12-29 design).
const _created = '2026-12-01T04:00:00.000Z';

Map<String, Object?> _staff(String id, String name, {bool busy = true, bool active = true}) => {
      'id': id,
      'name': name,
      'phone': '01722222222',
      'pin': '2222',
      'created_at': _created,
      'txn_count': busy ? 12 : 0,
      'cash_in_paisa': busy ? 250000 : 0,
      'cash_out_paisa': busy ? 70000 : 0,
      'flexi_paisa': 0,
      'lend_count': busy ? 2 : 0,
      'borrow_count': busy ? 1 : 0,
      'person_count': 0,
      'last_at': null,
      'activity': const [],
      'active': active,
    };

Future<Harness> _open(WidgetTester t, List<Object> staff) async {
  final h = await pumpApp(t);
  h.http.routes['GET /api/employees'] = FakeReply(200, staff);
  routerOf(t).go('/employees');
  await settle(t);
  return h;
}

Finder _card(String id) => find.byKey(Key('staff-card-$id'));
Finder _in(String id, String text) => find.descendant(of: _card(id), matching: find.text(text));

void main() {
  testWidgets('the count sits on the same line as সবাই', (t) async {
    await _open(t, [_staff('e1', 'রহিম'), _staff('e2', 'করিম')]);
    expect((t.getCenter(find.text('সবাই')).dy - t.getCenter(find.text('২ জন')).dy).abs(), lessThan(4));
  });

  testWidgets('each number comes before its label, on one line', (t) async {
    await _open(t, [_staff('e1', 'রহিম')]);
    for (final (value, label) in [('১২টি', 'হিসাব'), ('৳ ২,৫০০', 'ঢুকিয়েছে'), ('৳ ৭০০', 'বের করেছে'), ('৩টি', 'ধার')]) {
      final v = t.getRect(_in('e1', value)), l = t.getRect(_in('e1', label));
      expect((v.center.dy - l.center.dy).abs(), lessThan(4), reason: label);
      expect(v.right, lessThanOrEqualTo(l.left), reason: label);
    }
  });

  testWidgets('someone with no work says so instead of zeros', (t) async {
    await _open(t, [_staff('e1', 'সুমন', busy: false)]);
    expect(_in('e1', 'এখনো কোনো কাজ নেই'), findsOneWidget);
    expect(_in('e1', '০টি'), findsNothing);
    expect(_in('e1', '৳ ০'), findsNothing);
  });

  testWidgets('বন্ধ আছে is folded until tapped', (t) async {
    await _open(t, [_staff('e1', 'রহিম'), _staff('e2', 'করিম', active: false)]);
    expect(find.text('বন্ধ আছে'), findsOneWidget);
    expect(find.text('করিম'), findsNothing);
    await tapOn(t, find.text('বন্ধ আছে'));
    await t.pumpAndSettle();
    expect(find.text('করিম'), findsOneWidget);
  });

  testWidgets('the last card ends above the নতুন কর্মচারী button', (t) async {
    await _open(t, [for (var i = 1; i <= 6; i++) _staff('e$i', 'কর্মী $i')]);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -4000));
    await t.pumpAndSettle();
    expect(t.getRect(_card('e6')).bottom, lessThanOrEqualTo(t.getRect(find.byKey(const Key('staff-add'))).top));
  });
}
