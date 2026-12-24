import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/saved_popup.dart';
import '../shell/page_chrome.dart';
import 'khata_compose.dart';
import 'khata_data.dart';
import 'khata_detail.dart';
import 'khata_filter_sheet.dart';
import 'khata_list.dart';
import 'khata_logic.dart';
import 'new_person_sheet.dart';

/// খাতা (web People.tsx): the tabs নতুন লিখি / খাতা দেখি, the people and loans.
class KhataScreen extends ConsumerStatefulWidget {
  const KhataScreen({super.key});

  @override
  ConsumerState<KhataScreen> createState() => KhataScreenState();
}

class KhataScreenState extends ConsumerState<KhataScreen> {
  String pane = 'write';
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

  Future<void> _addPerson() async {
    final made = await showHisabSheet<NewPerson>(context, builder: (_) => const NewPersonSheet());
    if (made == null || !mounted) return;
    setState(() => personId = made.id);
    await _afterSave('খাতায় যোগ হয়েছে', made.name);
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
            await _afterSave('ধার সেভ হয়েছে', detail);
          },
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        if (open != null)
          PageChrome(
            title: open.name,
            onBack: () => setState(() => openId = ''),
            child: KhataDetail(
              group: open,
              isAdmin: s.isAdmin,
              digits: s.digits,
              onRepaid: (detail) => _afterSave('ফেরত সেভ হয়েছে', detail),
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: _Tab('নতুন লিখি', on: pane == 'write', onTap: () => setState(() => pane = 'write')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Tab('খাতা দেখি', on: pane == 'list', onTap: () => setState(() => pane = 'list')),
              ),
            ],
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
            ),
        ],
        compose,
      ],
    );
  }
}

/// One of the two khata tabs (`.khata-tabs` ledger / outline buttons).
class _Tab extends StatelessWidget {
  const _Tab(this.label, {required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const text = TextStyle(
      fontFamily: 'NotoSansBengali',
      fontFamilyFallback: ['HindSiliguri'],
      fontSize: 18,
      fontWeight: FontWeight.w700,
    );
    final child = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
    return Semantics(
      selected: on,
      child: on
          ? FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: shape, textStyle: text),
              onPressed: onTap,
              child: child,
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: shape,
                textStyle: text,
                foregroundColor: HisabColors.foreground,
                side: const BorderSide(color: HisabColors.border),
                backgroundColor: Colors.white,
              ),
              onPressed: onTap,
              child: child,
            ),
    );
  }
}
