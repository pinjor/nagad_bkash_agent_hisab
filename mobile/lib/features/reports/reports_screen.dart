import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../shell/page_chrome.dart';
import 'report_cards.dart';
import 'report_filter_sheet.dart';
import 'report_logic.dart';
import 'line_detail_sheet.dart';
import 'report_parts.dart';
import 'tothy_list.dart';
import '../../core/theme/hisab_palette.dart';

/// রিপোর্ট (web Reports.tsx). [initial] comes from `/reports?pocket=&kind=&range=`; a
/// pocket or kind there opens the focused view.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key, this.initial = const ReportFilter()});
  final ReportFilter initial;

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late ReportFilter filter = widget.initial;
  late final bool focused = widget.initial.pocket.isNotEmpty || widget.initial.kind.isNotEmpty;
  bool finding = false;

  /// হিসাব | তথ্য (BR-36); the focused view from হোম has no switch.
  String tab = 'hisab';
  final _query = TextEditingController();
  List<ReportDay> server = const [];
  List<PendingLine> pending = const [];
  String error = '';
  String openDate = '', dayStat = '';
  StreamSubscription<void>? _changes;
  int _fetches = 0;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() => filter = filter.copyWith(query: _query.text)));
    _changes = ref.read(localStoreProvider).changes().listen((_) => _loadLocal());
    unawaited(_loadLocal());
    unawaited(_fetch());
  }

  @override
  void dispose() {
    _changes?.cancel();
    _query.dispose();
    super.dispose();
  }

  /// Web `local` (useLiveQuery): the phone's rows, re-read on every local change.
  Future<void> _loadLocal() async {
    final snap = await ref.read(localStoreProvider).snapshot();
    if (mounted) setState(() => pending = pendingReportLines(snap));
  }

  /// Web fetch effect: while online, on open and on every filter change.
  Future<void> _fetch() async {
    if (!ref.read(hisabControllerProvider).online) return;
    final ticket = ++_fetches;
    final f = filter;
    try {
      final days = await ref
          .read(hisabApiProvider)
          .reportDays(range: f.range, kind: f.kind, pocket: f.pocket, from: f.from, to: f.to, voided: true);
      if (mounted && ticket == _fetches) {
        setState(() {
          server = days;
          error = '';
        });
      }
    } catch (_) {
      if (mounted && ticket == _fetches) {
        setState(() => error = tr('reports.028'));
      }
    }
  }

  void _setFilter(ReportFilter next) {
    final refetch = next.range != filter.range ||
        next.kind != filter.kind ||
        next.pocket != filter.pocket ||
        next.from != filter.from ||
        next.to != filter.to;
    setState(() => filter = next);
    if (refetch) unawaited(_fetch());
  }

  void _toggleSearch() => setState(() {
    finding = !finding;
    _query.clear();
  });

  Future<void> _openFilter() => showHisabSheet<void>(
    context,
    builder: (_) => ReportFilterSheet(initial: filter, onChanged: _setFilter),
  );

  /// Owner only (ADR-0017): a line's detail with এডিট, মুছুন and its history; রিপোর্ট reloads after a change.
  Future<void> _openLine(ReportLine line) => showHisabSheet<void>(
    context,
    builder: (_) => LineDetailSheet(line: line, onChanged: () => unawaited(_fetch())),
  );

  void _openDay(String date, String stat) => setState(() {
    openDate = date;
    dayStat = stat;
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (was != now) unawaited(_fetch());
    });
    final s = ref.watch(hisabControllerProvider);
    final digits = s.digits;
    final historyOnly = s.role == 'employee';
    final days = mergeReportDays(server, pending, filter);
    final listed = searchDays(days, filter.query, digits);
    final lines = [for (final d in listed) ...d.lines];
    final chosen = days.where((d) => d.date == openDate).firstOrNull;
    String count(int n) => tr('reports.027', {'p': formatNumber(n, digits)});
    final onOpen = s.role == 'admin' ? _openLine : null;

    if (focused) {
      final title = filter.pocket.isNotEmpty
          ? pocketText(filter.pocket)
          : (reportKinds.where((k) => k.$1 == filter.kind).firstOrNull?.$2 ?? tr('reports.029'));
      return ReportPage(onRefresh: _fetch, children: [
        PageChrome(
          onBack: () => context.go('/'),
          child: ReportSection(title: title, children: [
            ReportHint(count(countedLines(lines))),
            if (lines.isEmpty) ReportEmpty(tr('reports.030')),
            HisabCards(items: lines, digits: digits, onOpen: onOpen),
          ]),
        ),
      ]);
    }

    final tabs = HxSegmented<String>(
      key: const Key('report-tabs'),
      options: [('hisab', tr('reports.029'), MoneyKind.neutral), ('info', tr('reports.031'), MoneyKind.neutral)],
      value: tab,
      onChanged: (id) => setState(() => tab = id),
    );
    if (tab == 'info') return TothyPane(header: tabs);

    return ReportPage(onRefresh: _fetch, children: [
      if (chosen == null) tabs,
      if (chosen == null)
        RangeChips(
          value: filter.range,
          onChanged: (id) => _setFilter(filter.copyWith(range: id, from: '', to: '')),
        ),
      FinderBar(
        finding: finding,
        filterOn: filter.on,
        onSearch: _toggleSearch,
        onFilter: _openFilter,
        filterKey: const Key('report-filter'),
      ),
      if (finding)
        TextField(
          key: const Key('report-search'),
          controller: _query,
          autofocus: true,
          decoration: InputDecoration(hintText: tr('reports.032')),
        ),
      if (error.isNotEmpty) Text(error, style: TextStyle(color: context.hx.danger, fontWeight: FontWeight.w600)),
      if (!s.online) ReportHint(tr('reports.033')),
      if (chosen != null)
        PageChrome(
          onBack: () => _openDay('', ''),
          child: DayDetail(
            day: chosen,
            filter: filter,
            stat: dayStat,
            digits: digits,
            historyOnly: historyOnly,
            onStat: (stat) => setState(() => dayStat = stat),
            onOpen: onOpen,
          ),
        )
      else ...[
        if (!historyOnly)
          ReportSection(title: tr('reports.034'), children: [
            ReportSummary(
              items: lines,
              digits: digits,
              hint: '${rangeLabel(filter)} · ${kindText(filter.kind)} · ${pocketText(filter.pocket)} · ${count(countedLines(lines))}',
            ),
          ]),
        ReportSection(title: tr('reports.035'), children: [
          if (days.isEmpty) ReportEmpty(tr('reports.030')),
          if (days.isNotEmpty && listed.isEmpty) ReportEmpty(tr('khata.042')),
          if (listed.isNotEmpty)
            HxGroup(children: [
              for (final day in listed) DayRow(day: day, digits: digits, onOpen: () => _openDay(day.date, '')),
            ]),
        ]),
      ],
    ]);
  }
}
