import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// One picked image, already shrunk by the picker.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.contentType});
  final Uint8List bytes;
  final String contentType;
}

/// Camera and gallery, behind a provider so tests can hand in fake images.
abstract class PhotoSource {
  Future<List<PickedPhoto>> camera();
  Future<List<PickedPhoto>> gallery();
}

/// `image_picker` with the spec's limits: 1600 px wide, JPEG quality 80.
class ImagePickerSource implements PhotoSource {
  ImagePickerSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  static const _maxWidth = 1600.0;
  static const _quality = 80;

  @override
  Future<List<PickedPhoto>> camera() async {
    final file = await _picker.pickImage(source: ImageSource.camera, maxWidth: _maxWidth, imageQuality: _quality);
    return file == null ? const [] : [await _read(file)];
  }

  @override
  Future<List<PickedPhoto>> gallery() async {
    final files = await _picker.pickMultiImage(maxWidth: _maxWidth, imageQuality: _quality);
    return [for (final f in files) await _read(f)];
  }

  static Future<PickedPhoto> _read(XFile f) async =>
      PickedPhoto(bytes: await f.readAsBytes(), contentType: photoType(f.mimeType, f.name));
}

/// The upload content type: the picker's mime type, else from the file name; JPEG by default.
String photoType(String? mime, String name) {
  const allowed = {'image/jpeg', 'image/png', 'image/webp'};
  if (mime != null && allowed.contains(mime.toLowerCase())) return mime.toLowerCase();
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

final photoSourceProvider = Provider<PhotoSource>((ref) => ImagePickerSource());
