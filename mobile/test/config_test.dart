import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/config.dart';

void main() {
  test('apiBase defaults to production when no define is given', () {
    expect(AppConfig.apiBase, 'https://hisab.apptriangle.com');
  });
}
