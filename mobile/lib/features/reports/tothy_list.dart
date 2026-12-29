import '../../core/l10n/formats.dart';
import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/db/local_store.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../shell/page_chrome.dart';
import 'report_parts.dart';
import 'tothy_cache.dart';
import 'tothy_detail.dart';
import '../../core/theme/hisab_palette.dart';

// রিপোর্ট → তথ্য (BR-36), ported from the web's tothy-list.ts and TothyList.tsx.

Map<String, String> get infoKindLabel => {'CASH_IN': tr('entry.001'), 'CASH_OUT': tr('entry.002'), 'FLEXI': tr('pocket.FLEXI')};

/// Pending rows first, then the server's, each newest first; a row the server already has shows once, as the server's.
List<InfoRecord> mergeInfo(List<InfoRecord> server, List<InfoRecord> pending) {
  final known = {for (final r in server) r.txnId};
  int newest(InfoRecord a, InfoRecord b) => b.createdAt.compareTo(a.createdAt);
  return [
    ...pending.where((r) => !known.contains(r.txnId)).toList()..sort(newest),
    ...[...server]..sort(newest),
  ];
}

List<String> rowBadges(InfoRecord r, Set<String> photosWaiting) => [
      if (r.status == 'void') tr('reports.019'),
      if (r.pending) tr('reports.024'),
      if (photosWaiting.contains(r.phone)) tr('reports.045'),
    ];

/// The window the list asks the server for, by range chip (Asia/Dhaka).
({String from, String to}) infoWindow(String range, String today) {
  final back = switch (range) { 'today' => 0, '7' => 6, 'all' => 3650, _ => 29 };
  return (from: daysBefore(today, back), to: today);
}

/// The phone's own তথ্য rows, shaped like the server's (web `local` in TothyList.tsx).
List<InfoRecord> pendingInfo(LocalSnapshot snap) => [
      for (final info in snap.info)
        if (snap.transactions.where((t) => t.id == info.txnId).firstOrNull case final txn?)
          InfoRecord(
            txnId: info.txnId,
            date: txn.date,
            createdAt: info.createdAt,
            txnType: txn.txnType,
            amountPaisa: txn.amountPaisa,
            pocketId: snap.legs.where((l) => l.txnId == txn.id).firstOrNull?.pocketId ?? '',
            status: txn.status,
            phone: info.phone,
            name: info.name,
            address: info.address,
            remarks: info.remarks,
            writer: info.writer,
            photoCount: 0,
            pending: true,
          ),
    ];

bool infoMatches(InfoRecord r, String query) {
  final needle = normalizeDigits(query.trim()).toLowerCase();
  return needle.isEmpty || r.name.toLowerCase().contains(needle) || r.phone.contains(needle);
}

String infoStamp(int ms) => formatDate(currentLang, DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String(), DateStyle.stamp);

/// The তথ্য pane: search, range chips, the list, and a "তথ্য +" button. [header] (the
/// হিসাব | তথ্য switch) sits on top of the list, not on the detail page.
class TothyPane extends ConsumerStatefulWidget {
  const TothyPane({super.key, required this.header});
  final Widget header;

  @override
  ConsumerState<TothyPane> createState() => _TothyPaneState();
}

class _TothyPaneState extends ConsumerState<TothyPane> {
  final _query = TextEditingController();
  String _range = '30';
  List<InfoRecord> _server = const [];
  List<InfoRecord> _pending = const [];
  Set<String> _waiting = const {};
  String _error = '';
  InfoRecord? _open;
  StreamSubscription<void>? _changes;
  Timer? _debounce;
  int _fetches = 0;

  LocalStore get _store => ref.read(localStoreProvider);

  @override
  void initState() {
    super.initState();
    _query.addListener(_typed);
    _changes = _store.changes().listen((_) => _loadLocal());
    unawaited(_loadLocal());
    unawaited(_fetch());
  }

  @override
  void dispose() {
    _changes?.cancel();
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _typed() {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => unawaited(_fetch()));
  }

  Future<void> _loadLocal() async {
    final snap = await _store.snapshot();
    final waiting = await _store.pendingPhotoPhones();
    if (mounted) {
      setState(() {
        _pending = pendingInfo(snap);
        _waiting = waiting;
      });
    }
  }

  /// Online: ask the server (and keep an unfiltered list for offline). Offline: the last copy.
  Future<void> _fetch() async {
    final ticket = ++_fetches;
    final window = infoWindow(_range, dhakaToday());
    final q = normalizeDigits(_query.text.trim());
    if (!ref.read(hisabControllerProvider).online) {
      final cached = await loadInfoCache(_store);
      if (!mounted || ticket != _fetches) return;
      setState(() => _server = [
            for (final r in cached)
              if (r.date.compareTo(window.from) >= 0 && r.date.compareTo(window.to) <= 0) r,
          ]);
      return;
    }
    try {
      final rows = await ref.read(hisabApiProvider).info(from: window.from, to: window.to, q: q);
      if (!mounted || ticket != _fetches) return;
      setState(() {
        _server = rows;
        _error = '';
      });
      if (q.isEmpty) await saveInfoCache(_store, rows);
    } catch (_) {
      if (mounted && ticket == _fetches) setState(() => _error = tr('reports.046'));
    }
  }

  void _close() {
    setState(() => _open = null);
    unawaited(_fetch());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (was != now) unawaited(_fetch());
    });
    final s = ref.watch(hisabControllerProvider);
    final digits = s.digits;
    final open = _open;
    if (open != null) {
      return ReportPage(children: [
        PageChrome(title: open.name, note: tr('shell.073'), onBack: _close, child: TothyDetail(record: open, onChanged: (r) => setState(() => _open = r))),
      ]);
    }
    final rows = mergeInfo(_server, _pending).where((r) => infoMatches(r, _query.text)).toList();
    return Stack(children: [
      ReportPage(onRefresh: _fetch, children: [
        widget.header,
        TextField(
          key: const Key('tothy-search'),
          controller: _query,
          decoration: InputDecoration(hintText: tr('reports.047'), prefixIcon: const Icon(Icons.search)),
        ),
        RangeChips(
          value: _range,
          onChanged: (id) {
            setState(() => _range = id);
            unawaited(_fetch());
          },
        ),
        if (_error.isNotEmpty) Text(_error, style: TextStyle(color: context.hx.danger, fontWeight: FontWeight.w600)),
        if (!s.online) ReportHint(tr('reports.033')),
        if (rows.isEmpty)
          HxEmpty(icon: 'user', title: tr('reports.048'))
        else ...[
          ReportHint(tr('reports.049', {'p': formatNumber(rows.length, digits)})),
          HxGroup(children: [
            for (final r in rows)
              _InfoRow(record: r, badges: rowBadges(r, _waiting), digits: digits, onOpen: () => setState(() => _open = r)),
          ]),
        ],
        const SizedBox(height: 72), // room above the button
      ]),
      Positioned(
        right: Hx.s4,
        bottom: Hx.s4,
        child: FloatingActionButton.extended(
          key: const Key('tothy-fab'),
          heroTag: 'tothy-fab',
          backgroundColor: context.hx.brand,
          foregroundColor: context.hx.onBrand,
          onPressed: () => context.go('/entry?info=1'),
          icon: const Icon(Icons.badge_outlined),
          label: Text(tr('shell.072'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.record, required this.badges, required this.digits, required this.onOpen});
  final InfoRecord record;
  final List<String> badges;
  final Digits digits;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final out = r.txnType == 'CASH_OUT';
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PocketAvatar(pocketId: r.pocketId.isEmpty ? 'CASH' : r.pocketId, size: 38),
          const SizedBox(width: Hx.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              Text(r.name, style: context.hx.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text('${r.phone} · ${infoKindLabel[r.txnType] ?? r.txnType} · ${infoStamp(r.createdAt)}', style: context.hx.caption),
              if (r.photoCount > 0 || badges.isNotEmpty)
                Wrap(spacing: Hx.s2, runSpacing: Hx.s1, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (r.photoCount > 0) Text(tr('reports.050', {'p': formatNumber(r.photoCount, digits)}), style: context.hx.caption),
                  for (final b in badges) InfoBadge(b),
                ]),
            ]),
          ),
          const SizedBox(width: Hx.s2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              taka(r.amountPaisa, digits),
              style: context.hx.bodyStrong.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: out ? context.hx.moneyOut : context.hx.moneyIn),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A small pill: বাতিল in red, the others in amber.
class InfoBadge extends StatelessWidget {
  const InfoBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final voided = text == tr('reports.019');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(color: voided ? context.hx.moneyOutSoft : context.hx.warnSoft, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: voided ? context.hx.danger : context.hx.warn)),
    );
  }
}
