// খাতা data, ported from the web's People.tsx `load`.
import 'dart:convert';

import '../../core/api/hisab_api.dart';
import '../../core/api/models.dart';
import '../../core/db/local_store.dart';
import '../../core/ledger/ledger_view.dart';

/// A person in the khata; [pending] = still only on this phone.
class KhataPerson {
  const KhataPerson({
    required this.id,
    required this.name,
    required this.phone,
    this.writer = '',
    this.pending = false,
  });
  final String id, name, phone, writer;
  final bool pending;
}

class KhataData {
  const KhataData({required this.people, required this.loans});
  final List<KhataPerson> people;
  final List<LoanView> loans;
}

/// Online: `/api/people` + `/api/loans`; offline or on any error: the cached copy.
/// Server people come first, then local people the server does not have yet. Loans
/// include the pending ones, named from both lists.
Future<KhataData> loadKhata({required LocalStore store, required HisabApi api, required bool online}) async {
  final snap = await store.snapshot();
  final localPeople = [
    for (final p in snap.people) KhataPerson(id: p.id, name: p.name, phone: p.phone, writer: p.writer, pending: true),
  ];

  KhataData show(List<CachedPerson> peopleRows, List<CachedLoan> loanRows) {
    final names = <String, String>{for (final p in peopleRows) p.id: p.name, for (final p in localPeople) p.id: p.name};
    final ids = {for (final p in peopleRows) p.id};
    return KhataData(
      people: [
        for (final p in peopleRows) KhataPerson(id: p.id, name: p.name, phone: p.phone, writer: p.writer ?? ''),
        ...localPeople.where((p) => !ids.contains(p.id)),
      ],
      loans: loansWithPending(loanRows, snap.loans, snap.events, names),
    );
  }

  Future<KhataData> cached() async {
    final raw = (await store.settings()).cacheJson;
    final cache = raw == null || raw.isEmpty ? null : LedgerCache.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return show(cache?.people ?? const [], cache?.loans ?? const []);
  }

  if (!online) return cached();
  try {
    final results = await Future.wait([api.people(), api.loans()]);
    final people = (results[0] as List<Person>).map((p) => p.toCached()).toList();
    return show(people, results[1] as List<CachedLoan>);
  } catch (_) {
    return cached();
  }
}
