import '../../core/l10n/text.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../entry/photo_source.dart';
import '../entry/tothy_logic.dart';
import 'info_edit_sheet.dart';
import 'tothy_list.dart' show InfoBadge, infoKindLabel, infoStamp;
import '../../core/theme/hisab_palette.dart';

/// Owner photo bytes fetched this session, by photo id (spec: kept in memory only).
final photoBytesCacheProvider = Provider<Map<String, Uint8List>>((ref) => {});

/// One তথ্য record (BR-36), web TothyDetail.tsx. Only the owner sees and deletes photos;
/// staff see a count and never ask for photo bytes.
class TothyDetail extends ConsumerStatefulWidget {
  const TothyDetail({super.key, required this.record, this.onChanged});
  final InfoRecord record;

  /// After the owner's তথ্য এডিট (ADR-0019): the record as saved.
  final ValueChanged<InfoRecord>? onChanged;

  @override
  ConsumerState<TothyDetail> createState() => _TothyDetailState();
}

class _TothyDetailState extends ConsumerState<TothyDetail> {
  late InfoRecord _record = widget.record;
  late int _count = widget.record.photoCount;
  List<CustomerPhoto> _photos = const [];
  final Map<String, Uint8List> _bytes = {};
  String _note = '';
  int _loads = 0;

  bool get _owner => ref.read(hisabControllerProvider).role == 'admin';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final r = widget.record;
    if (!ref.read(hisabControllerProvider).online || r.pending) return;
    final ticket = ++_loads;
    final api = ref.read(hisabApiProvider);
    try {
      final hit = await api.customer(r.phone);
      if (!mounted || ticket != _loads) return;
      final owner = _owner;
      setState(() {
        _count = hit.photoCount;
        _photos = owner ? hit.photos : const [];
      });
      if (!owner) return;
      final cache = ref.read(photoBytesCacheProvider);
      for (final p in hit.photos) {
        final bytes = cache[p.id] ?? await api.photoBytes(p.id).then<Uint8List?>((b) => b, onError: (_) => null);
        if (bytes == null) continue;
        cache[p.id] = bytes;
        if (mounted && ticket == _loads) setState(() => _bytes[p.id] = bytes);
      }
    } catch (_) {
      // offline or a server error: the record still shows
    }
  }

  Future<void> _edit() async {
    setState(() => _note = '');
    final saved = await showHisabSheet<InfoRecord>(context, builder: (_) => InfoEditSheet(record: _record));
    if (saved == null || !mounted) return;
    setState(() {
      _record = saved;
      _note = tr('khata.057');
    });
    widget.onChanged?.call(saved);
    unawaited(ref.read(hisabControllerProvider.notifier).syncNow());
  }

  Future<void> _view(CustomerPhoto p) async {
    final bytes = _bytes[p.id];
    if (bytes == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => Dialog(
        insetPadding: const EdgeInsets.all(Hx.s3),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))),
          Padding(
            padding: const EdgeInsets.all(Hx.s3),
            child: Row(children: [
              Expanded(child: Text(photoKindLabel(p.kind), style: context.hx.bodyStrong)),
              OutlinedButton.icon(
                onPressed: () => _delete(dialog, p),
                icon: const Icon(Icons.delete_outline),
                label: Text(tr('shell.042')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _delete(BuildContext viewer, CustomerPhoto p) async {
    final ok = await showDialog<bool>(
      context: viewer,
      builder: (context) => AlertDialog(
        title: Text(tr('reports.036')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('shell.043'))),
          FilledButton(
            key: const Key('photo-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: context.hx.danger, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('shell.042')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(hisabApiProvider).deletePhoto(p.id);
      ref.read(photoBytesCacheProvider).remove(p.id);
      if (viewer.mounted) Navigator.pop(viewer);
      if (mounted) setState(() => _bytes.remove(p.id));
      await _load();
    } catch (_) {
      if (mounted) setState(() => _note = tr('reports.037'));
    }
  }

  Future<void> _add(Digits digits) async {
    setState(() => _note = '');
    final List<PickedPhoto> picked;
    try {
      picked = await ref.read(photoSourceProvider).gallery();
    } catch (_) {
      if (mounted) setState(() => _note = tr('entry.026'));
      return;
    }
    final fine = [for (final p in picked) if (p.bytes.length <= photoMaxBytes) p];
    if (!mounted) return;
    if (fine.length < picked.length) setState(() => _note = tr('entry.026'));
    if (fine.isEmpty) return;
    await ref.read(localStoreProvider).queuePhotos(widget.record.phone, [
      for (var i = 0; i < fine.length; i++)
        (kind: _count + i == 0 ? 'nid' : 'photo', bytes: fine[i].bytes, contentType: fine[i].contentType),
    ]);
    if (!mounted) return;
    setState(() => _note = tr('reports.038', {'p': formatNumber(fine.length, digits)}));
    await ref.read(hisabControllerProvider.notifier).syncNow();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(hisabControllerProvider);
    final digits = s.digits;
    final owner = s.role == 'admin';
    final r = _record;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: Hx.s3, children: [
      if (r.status == 'void') Align(alignment: Alignment.centerLeft, child: InfoBadge(tr('reports.019'))),
      if (owner && r.status == 'active' && !r.pending)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('info-edit'),
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(tr('khata.052')),
          ),
        ),
      Material(
        color: context.hx.surface,
        borderRadius: Hx.surfaceRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s2),
          child: Column(children: [
            _Line(tr('shell.007'), r.phone),
            _Line(tr('reports.039'), '${taka(r.amountPaisa, digits)} · ${infoKindLabel[r.txnType] ?? r.txnType}'),
            if (r.address.isNotEmpty) _Line(tr('entry.029'), r.address),
            if (r.remarks.isNotEmpty) _Line(tr('entry.031'), r.remarks),
            if (r.writer.isNotEmpty) _Line(tr('reports.040'), r.writer),
            _Line(tr('khata.025'), infoStamp(r.createdAt)),
          ]),
        ),
      ),
      Text(tr('entry.012'), style: context.hx.heading),
      if (!owner)
        Text(tr('reports.041', {'p': formatNumber(_count, digits)}), style: context.hx.label)
      else if (_photos.isEmpty)
        Text(r.pending ? tr('reports.042') : tr('reports.043'), style: context.hx.label)
      else
        Wrap(spacing: Hx.s2, runSpacing: Hx.s2, children: [
          for (final p in _photos) _Tile(photo: p, bytes: _bytes[p.id], onTap: () => _view(p)),
        ]),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => _add(digits),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(tr('reports.044')),
        ),
      ),
      if (_note.isNotEmpty) Text(_note, style: context.hx.label),
    ]);
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Hx.s2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: context.hx.label),
          const SizedBox(width: Hx.s3),
          Expanded(child: Text(value, textAlign: TextAlign.end, style: context.hx.bodyStrong)),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.photo, required this.bytes, required this.onTap});
  final CustomerPhoto photo;
  final Uint8List? bytes;
  final VoidCallback onTap;

  static const _size = 96.0;

  @override
  Widget build(BuildContext context) {
    final b = bytes;
    return InkWell(
      key: Key('tothy-photo-${photo.id}'),
      onTap: onTap,
      borderRadius: Hx.controlRadius,
      child: SizedBox(
        width: _size,
        child: Column(mainAxisSize: MainAxisSize.min, spacing: Hx.s1, children: [
          ClipRRect(
            borderRadius: Hx.controlRadius,
            child: b == null
                ? Container(
                    width: _size,
                    height: _size,
                    color: context.hx.surfaceSunk,
                    alignment: Alignment.center,
                    child: const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : Image.memory(
                    b,
                    width: _size,
                    height: _size,
                    fit: BoxFit.cover,
                    semanticLabel: photoKindLabel(photo.kind),
                    errorBuilder: (_, _, _) => Container(width: _size, height: _size, color: context.hx.surfaceSunk),
                  ),
          ),
          Text(photoKindLabel(photo.kind), style: context.hx.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}
