import 'dart:convert';
import 'dart:io';

/// The shared web ↔ mobile parity cases. `flutter test` runs from `mobile/`.
Map<String, dynamic> loadFixture() {
  final file = File('../docs/reference/fixtures/parity-cases.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

/// Cases of one fixture section, typed as maps.
List<Map<String, dynamic>> fixtureCases(String section) =>
    (loadFixture()[section] as List).cast<Map<String, dynamic>>();
