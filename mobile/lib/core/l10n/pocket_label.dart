// A pocket's name in the reader's language (ADR-0026); null for an unknown id.
import '../pockets.dart';
import 'formats.dart';
import 'text.dart';

String? pocketLabel(Object? id) {
  final pocket = seedPockets.where((p) => p.id == id).firstOrNull;
  return pocket == null ? null : pocketName(currentLang, pocket.id, pocket.nameBn);
}
