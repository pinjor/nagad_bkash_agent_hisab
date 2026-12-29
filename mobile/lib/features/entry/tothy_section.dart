import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/taka_field.dart';
import '../reports/tothy_cache.dart';
import 'photo_source.dart';
import 'tothy_logic.dart';
import '../../core/theme/hisab_palette.dart';

/// The তথ্য section's state: its text fields, open flag and photos. The entry
/// screen owns it, reads [value] to check and save, and calls [reset] after a save.
class TothyForm extends ChangeNotifier {
  TothyForm({this._open = false});

  final phone = TextEditingController();
  final name = TextEditingController();
  final address = TextEditingController();
  final remarks = TextEditingController();
  bool _open;
  List<TothyPhoto> _photos = const [];

  bool get open => _open;
  List<TothyPhoto> get photos => _photos;

  TothyValue get value => TothyValue(
        open: _open,
        phone: phone.text,
        name: name.text,
        address: address.text,
        remarks: remarks.text,
        photos: _photos,
      );

  void toggle() {
    _open = !_open;
    notifyListeners();
  }

  void setPhotos(List<TothyPhoto> photos) {
    _photos = List.unmodifiable(photos);
    notifyListeners();
  }

  void reset({required bool open}) {
    for (final c in [phone, name, address, remarks]) {
      c.clear();
    }
    _photos = const [];
    _open = open;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final c in [phone, name, address, remarks]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// তথ্য (BR-36): optional customer details saved with the entry (web TothySection.tsx).
class TothySection extends ConsumerStatefulWidget {
  const TothySection({super.key, required this.form, required this.pocket, required this.entryPhone});
  final TothyForm form;
  final String pocket;

  /// The entry's own phone field; its number is the customer's unless [pocket] needs its own.
  final TextEditingController entryPhone;

  @override
  ConsumerState<TothySection> createState() => _TothySectionState();
}

class _TothySectionState extends ConsumerState<TothySection> {
  int _known = 0;
  String _looked = '';
  String _problem = '';

  TothyForm get _form => widget.form;

  @override
  void initState() {
    super.initState();
    _form.addListener(_changed);
    _form.phone.addListener(_lookup);
    widget.entryPhone.addListener(_lookup);
    WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
  }

  @override
  void didUpdateWidget(TothySection old) {
    super.didUpdateWidget(old);
    if (old.entryPhone != widget.entryPhone) {
      old.entryPhone.removeListener(_lookup);
      widget.entryPhone.addListener(_lookup);
    }
    if (old.pocket != widget.pocket) WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
  }

  @override
  void dispose() {
    _form.removeListener(_changed);
    _form.phone.removeListener(_lookup);
    widget.entryPhone.removeListener(_lookup);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
    _lookup();
  }

  /// When the phone becomes valid: fill name and address from the server, or offline
  /// from the last fetched records, and show how many photos it already has.
  void _lookup() {
    if (!mounted) return;
    final phone = tothyPhone(_form.value, widget.pocket, widget.entryPhone.text);
    final key = _form.open && phoneOk(phone) ? phone : '';
    if (key == _looked) return;
    _looked = key;
    if (_known != 0) setState(() => _known = 0);
    if (key.isEmpty) return;
    unawaited(() async {
      ({String name, String address, int photos})? hit;
      if (ref.read(hisabControllerProvider).online) {
        try {
          final c = await ref.read(hisabApiProvider).customer(key);
          if (c.found) hit = (name: c.name, address: c.address, photos: c.photoCount);
        } on ApiError {
          // server unreachable: fall back to the cached records below
        }
      }
      if (hit == null) {
        final r = latestFor(await loadInfoCache(ref.read(localStoreProvider)), key);
        if (r != null) hit = (name: r.name, address: r.address, photos: r.photoCount);
      }
      if (!mounted || _looked != key || hit == null) return;
      final found = hit;
      setState(() => _known = found.photos);
      if (_form.name.text.trim().isEmpty && _form.address.text.trim().isEmpty) {
        _form.name.text = found.name;
        _form.address.text = found.address;
      }
    }());
  }

  Future<void> _add(Future<List<PickedPhoto>> Function() pick) async {
    setState(() => _problem = '');
    final List<PickedPhoto> picked;
    try {
      picked = await pick();
    } catch (_) {
      if (mounted) setState(() => _problem = tr('entry.026'));
      return;
    }
    if (!mounted) return;
    final next = [..._form.photos];
    for (final p in picked) {
      if (p.bytes.length > photoMaxBytes) {
        setState(() => _problem = tr('entry.026'));
        continue;
      }
      next.add(TothyPhoto(kind: next.isEmpty ? 'nid' : 'photo', bytes: p.bytes, contentType: p.contentType));
    }
    if (next.length != _form.photos.length) _form.setPhotos(next);
  }

  void _cycle(int i) => _form.setPhotos([
        for (var n = 0; n < _form.photos.length; n++) n == i ? _form.photos[n].withKind(nextKind(_form.photos[n].kind)) : _form.photos[n],
      ]);

  void _remove(int i) => _form.setPhotos([..._form.photos]..removeAt(i));

  @override
  Widget build(BuildContext context) {
    final digits = ref.watch(hisabControllerProvider.select((s) => s.digits));
    final source = ref.watch(photoSourceProvider);
    final open = _form.open;
    return SendCard(children: [
      Semantics(
        expanded: open,
        button: true,
        child: InkWell(
          key: const Key('tothy-toggle'),
          borderRadius: Hx.controlRadius,
          onTap: _form.toggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Hx.s1),
            child: Row(children: [
              Icon(Icons.badge_outlined, color: context.hx.brand),
              const SizedBox(width: Hx.s3),
              Expanded(child: Text(tr('entry.027'), style: context.hx.bodyStrong)),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 150),
                child: Icon(Icons.expand_more, color: context.hx.inkMuted),
              ),
            ]),
          ),
        ),
      ),
      if (open) ...[
        if (ownPhone(widget.pocket))
          SendInput(
            fieldKey: const Key('tothy-phone'),
            label: tr('shell.007'),
            hint: tr('entry.017'),
            controller: _form.phone,
            keyboard: TextInputType.phone,
            formatters: const [phoneDigitsFormatter],
          ),
        SendInput(fieldKey: const Key('tothy-name'), label: tr('shell.078'), hint: tr('entry.028'), controller: _form.name, max: 80),
        SendInput(
          fieldKey: const Key('tothy-address'),
          label: tr('entry.029'),
          hint: tr('entry.030'),
          controller: _form.address,
          max: 200,
          need: false,
        ),
        SendInput(
          fieldKey: const Key('tothy-remarks'),
          label: tr('entry.031'),
          hint: tr('entry.032'),
          controller: _form.remarks,
          max: 300,
          need: false,
        ),
        _Photos(
          photos: _form.photos,
          known: _known,
          digits: digits,
          problem: _problem,
          onCycle: _cycle,
          onRemove: _remove,
          onCamera: () => _add(source.camera),
          onGallery: () => _add(source.gallery),
        ),
      ],
    ]);
  }
}

class _Photos extends StatelessWidget {
  const _Photos({
    required this.photos,
    required this.known,
    required this.digits,
    required this.problem,
    required this.onCycle,
    required this.onRemove,
    required this.onCamera,
    required this.onGallery,
  });
  final List<TothyPhoto> photos;
  final int known;
  final Digits digits;
  final String problem;
  final void Function(int) onCycle, onRemove;
  final VoidCallback onCamera, onGallery;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Hx.s2,
        children: [
          FieldLabel(tr('entry.012'), need: false),
          if (known > 0) Text(tr('entry.033', {'p': formatNumber(known, digits)}), style: context.hx.caption),
          if (photos.isNotEmpty)
            Wrap(spacing: Hx.s2, runSpacing: Hx.s2, children: [
              for (var i = 0; i < photos.length; i++) _Thumb(index: i, photo: photos[i], onCycle: onCycle, onRemove: onRemove),
            ]),
          Wrap(spacing: Hx.s2, runSpacing: Hx.s2, children: [
            OutlinedButton.icon(onPressed: onCamera, icon: const Icon(Icons.photo_camera_outlined), label: Text(tr('entry.034'))),
            OutlinedButton.icon(onPressed: onGallery, icon: const Icon(Icons.photo_library_outlined), label: Text(tr('entry.035'))),
          ]),
          if (problem.isNotEmpty) Text(problem, style: context.hx.label.copyWith(color: context.hx.danger)),
        ],
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.index, required this.photo, required this.onCycle, required this.onRemove});
  final int index;
  final TothyPhoto photo;
  final void Function(int) onCycle, onRemove;

  static const _size = 76.0;

  @override
  Widget build(BuildContext context) => SizedBox(
        key: ValueKey('tothy-thumb-$index'),
        width: _size,
        child: Column(mainAxisSize: MainAxisSize.min, spacing: Hx.s1, children: [
          Stack(children: [
            ClipRRect(
              borderRadius: Hx.controlRadius,
              child: Image.memory(
                photo.bytes,
                width: _size,
                height: _size,
                fit: BoxFit.cover,
                semanticLabel: photoKindLabel(photo.kind),
                errorBuilder: (_, _, _) => Container(
                  width: _size,
                  height: _size,
                  color: context.hx.surfaceSunk,
                  child: Icon(Icons.broken_image_outlined, color: context.hx.inkSubtle),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                key: ValueKey('tothy-remove-$index'),
                tooltip: tr('entry.036'),
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(backgroundColor: context.hx.scrim, foregroundColor: context.hx.onBrand),
                iconSize: 16,
                onPressed: () => onRemove(index),
                icon: const Icon(Icons.close),
              ),
            ),
          ]),
          InkWell(
            key: ValueKey('tothy-kind-$index'),
            borderRadius: Hx.controlRadius,
            onTap: () => onCycle(index),
            child: Container(
              width: _size,
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(color: context.hx.brandSoft, borderRadius: Hx.controlRadius),
              child: Text(
                photoKindLabel(photo.kind),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.hx.caption.copyWith(color: context.hx.brand, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ]),
      );
}
