import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A random v4 UUID, the same format as the web's `newId()`.
String newId() => _uuid.v4();
