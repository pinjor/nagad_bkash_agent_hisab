// তথ্য (BR-36) rules, ported from the web's src/features/entry/tothy.ts.
import '../../core/l10n/text.dart';
import 'dart:typed_data';

import '../../core/money.dart';
import 'entry_logic.dart';

/// At most this many photos per save (spec: Constraints).
const maxPhotos = 6;

/// The server refuses bigger photos (`PHOTO_MAX_BYTES`).
const photoMaxBytes = 2000000;

const photoKinds = ['nid', 'photo', 'birth', 'other'];

String photoKindLabel(String kind) => switch (kind) {
      'nid' => tr('entry.021'),
      'photo' => tr('entry.012'),
      'birth' => tr('entry.022'),
      _ => tr('entry.023'),
    };

/// The kind chip cycles nid → photo → birth → other → nid.
String nextKind(String kind) => photoKinds[(photoKinds.indexOf(kind) + 1) % photoKinds.length];

class TothyPhoto {
  const TothyPhoto({required this.kind, required this.bytes, required this.contentType});
  final String kind, contentType;
  final Uint8List bytes;
  TothyPhoto withKind(String k) => TothyPhoto(kind: k, bytes: bytes, contentType: contentType);
}

class TothyValue {
  const TothyValue({
    this.open = false,
    this.phone = '',
    this.name = '',
    this.address = '',
    this.remarks = '',
    this.photos = const [],
  });
  final bool open;
  final String phone, name, address, remarks;
  final List<TothyPhoto> photos;

  TothyValue copyWith({bool? open, String? phone, String? name, String? address, String? remarks, List<TothyPhoto>? photos}) =>
      TothyValue(
        open: open ?? this.open,
        phone: phone ?? this.phone,
        name: name ?? this.name,
        address: address ?? this.address,
        remarks: remarks ?? this.remarks,
        photos: photos ?? this.photos,
      );
}

/// PHARMA and MOBILE entries store no phone (BR-14), so the তথ্য section asks for its own.
bool ownPhone(String pocket) => skipsPhone(pocket);

String tothyPhone(TothyValue v, String pocket, String entryPhone) => phoneDigits(ownPhone(pocket) ? v.phone : entryPhone);

/// The first problem with the section; null when closed or fine (web `tothyError`).
String? tothyError(TothyValue v, String pocket) {
  if (!v.open) return null;
  if (ownPhone(pocket) && !phoneOk(phoneDigits(v.phone))) return tr('core.015');
  if (v.name.trim().isEmpty) return tr('entry.024');
  if (v.photos.length > maxPhotos) return tr('entry.025');
  return null;
}
