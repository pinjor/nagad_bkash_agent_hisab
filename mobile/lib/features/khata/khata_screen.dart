import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/kind_toggle.dart';
import '../../core/widgets/saved_popup.dart';
import '../shell/page_chrome.dart';
import 'khata_compose.dart';
import 'khata_data.dart';
import 'khata_detail.dart';
import 'khata_filter_sheet.dart';
import 'khata_list.dart';
import 'khata_logic.dart';
import 'new_person_sheet.dart';
import '../../core/ui/pull_refresh.dart';

/// খাতা (web People.tsx): the tabs নতুন লিখি / খাতা দেখি, the people and loans.
class KhataScreen extends ConsumerStatefulWidget {
  const KhataScreen({super.key});

  @override
  ConsumerState<KhataScreen> createState() => KhataScreenState();
}

class KhataScreenState extends ConsumerState<KhataScreen> {
  String pane = 'list'; // redesign (ADR-0012): the khata opens on the list
  String personId = '';
  KhataData data = const KhataData(people: [], loans: []);
  String openId = '';
  KhataFilter filter = const KhataFilter();
  bool finding = false;
  final _query = TextEditingController();
  int _loads = 0;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() => filter = filter.copyWith(query: _query.text)));
    unawaited(reload());
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    finding = !finding;
    _query.clear();
  });

  Future<void> _openFilter() => showHisabSheet<void>(
    context,
    builder: (_) => KhataFilterSheet(initial: filter, onChanged: (f) => setState(() => filter = f)),
  );

  /// People.tsx `load`: runs on open, when the network comes or goes, and after a save.
  Future<void> reload() async {
    final ticket = ++_loads;
    final next = await loadKhata(
      store: ref.read(localStoreProvider),
      api: ref.read(hisabApiProvider),
      online: ref.read(hisabControllerProvider).online,
    );
    if (mounted && ticket == _loads) setState(() => data = next);
  }

  Future<void> _afterSave(String title, String detail) async {
    unawaited(showSavedPopup(context, title: title, detail: detail));
    await ref.read(hisabControllerProvider.notifier).syncNow();
    await reload();
  }

  /// After an owner এডিট or বাতিল (ADR-0018): the server already has it; sync and reload.
  Future<void> _afterOwner() async {
    await ref.read(hisabControllerProvider.notifier).syncNow();
    await reload();
  }

  Future<void> _addPerson() async {
    final made = await showHisabSheet<NewPerson>(context, builder: (_) => const NewPersonSheet());
    if (made == null || !mounted) return;
    setState(() => personId = made.id);
    await _afterSave(tr('khata.069'), made.name);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (was != now) unawaited(reload());
    });
    final s = ref.watch(hisabControllerProvider);
    final groups = khataGroups(data);
    final open = groups.where((g) => g.id == openId).firstOrNull;
    final compose = Offstage(
      offstage: pane != 'write' || open != null,
      child: TickerMode(
        enabled: pane == 'write' && open == null,
        child: KhataCompose(
          people: data.people,
          personId: personId,
          onPerson: (id) => setState(() => personId = id),
          onAddPerson: _addPerson,
          onSaved: (detail) async {
            setState(() => pane = 'list');
            await _afterSave(tr('khata.070'), detail);
          },
        ),
      ),
    );
    return PullRefresh(then: reload, child: ListView(
      physics: pullPhysics,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (open != null)
          PageChrome(
            title: open.name,
            onBack: () => setState(() => openId = ''),
            child: KhataDetail(
              group: open,
              isAdmin: s.isAdmin,
              digits: s.digits,
              onRepaid: (detail) => _afterSave(tr('khata.071'), detail),
              onChanged: _afterOwner,
              onGone: () {
                setState(() => openId = '');
                unawaited(showSavedPopup(context, title: tr('khata.058'), detail: open.name));
              },
            ),
          )
        else ...[
          KindToggle(
            items: [('list', tr('khata.072'), true), ('write', tr('khata.041'), true)],
            value: pane,
            onChanged: (id) => setState(() => pane = id),
            neutral: true,
          ),
          const SizedBox(height: 12),
          if (pane == 'list')
            KhataList(
              anyone: groups.isNotEmpty,
              listed: listKhata(groups, filter, s.digits),
              digits: s.digits,
              finding: finding,
              filterOn: filter.on,
              query: _query,
              onSearch: _toggleSearch,
              onFilter: _openFilter,
              onOpen: (id) => setState(() {
                openId = id;
                pane = 'list';
              }),
              onWrite: () => setState(() => pane = 'write'),
            ),
        ],
        compose,
      ],
    ));
  }
}
