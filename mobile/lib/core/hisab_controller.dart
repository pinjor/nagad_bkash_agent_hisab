import 'l10n/stored.dart';
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/models.dart';
import 'db/database.dart';
import 'db/local_store.dart';
import 'l10n/text.dart';
import 'ledger/ledger_view.dart';
import 'money.dart';
import 'providers.dart';

const _keep = Object();

/// What every screen reads: the Flutter version of the web's `useHisab()` state.
class HisabState {
  const HisabState({
    required this.ready,
    required this.online,
    required this.serverOk,
    required this.authed,
    required this.pending,
    required this.view,
    required this.role,
    required this.userName,
    required this.shopName,
    required this.digits,
    required this.configured,
    required this.settings,
    this.pendingPhotos = 0,
    this.theme = 'light',
    this.lang = Lang.bn,
  });

  static const initial = HisabState(
    ready: false,
    online: false,
    serverOk: true,
    authed: false,
    pending: 0,
    view: LedgerView.empty,
    role: null,
    userName: '',
    shopName: storedShopDefault,
    digits: Digits.bn,
    configured: false,
    settings: null,
  );

  final bool ready, online, serverOk, authed;
  final int pending;

  /// তথ্য photos still to upload; not part of [pending] ("ফোনে N" is unchanged).
  final int pendingPhotos;
  final LedgerView view;

  /// `admin` or `employee`; null when logged out.
  final String? role;
  final String userName, shopName;
  final Digits digits;

  /// থিম on this phone (`settings.theme`): `light`, `dark` or `system` (ADR-0025).
  final String theme;

  /// ভাষা of the logged-in account, or the phone's digits when it never chose (ADR-0026).
  final Lang lang;

  /// `view.configured || settings.configured` (as the web).
  final bool configured;
  final SettingsRow? settings;

  bool get isAdmin => role == 'admin';

  HisabState copyWith({
    bool? ready,
    bool? online,
    bool? serverOk,
    bool? authed,
    int? pending,
    int? pendingPhotos,
    LedgerView? view,
    Object? role = _keep,
    String? userName,
    String? shopName,
    Digits? digits,
    String? theme,
    Lang? lang,
    bool? configured,
    Object? settings = _keep,
  }) =>
      HisabState(
        ready: ready ?? this.ready,
        online: online ?? this.online,
        serverOk: serverOk ?? this.serverOk,
        authed: authed ?? this.authed,
        pending: pending ?? this.pending,
        pendingPhotos: pendingPhotos ?? this.pendingPhotos,
        view: view ?? this.view,
        role: identical(role, _keep) ? this.role : role as String?,
        userName: userName ?? this.userName,
        shopName: shopName ?? this.shopName,
        digits: digits ?? this.digits,
        theme: theme ?? this.theme,
        lang: lang ?? this.lang,
        configured: configured ?? this.configured,
        settings: identical(settings, _keep) ? this.settings : settings as SettingsRow?,
      );
}

/// Ported from the web's Provider.tsx: recomputes the merged ledger on every local
/// change, and syncs on start, on reconnect and every 15 s while online and logged in.
class HisabController extends Notifier<HisabState> {
  StreamSubscription<void>? _changes;
  StreamSubscription<void>? _ticks;
  int _generation = 0;

  @override
  HisabState build() {
    final store = ref.watch(localStoreProvider);
    _changes = store.changes().listen((_) => _recompute());
    _ticks = ref.watch(syncTicksProvider).listen((_) {
      if (state.online && state.authed) unawaited(syncNow());
    });
    ref.listen<AsyncValue<bool>>(onlineProvider, (previous, next) {
      final on = next.value ?? false;
      final was = state.online;
      state = state.copyWith(online: on);
      if (on && !was && state.authed) unawaited(syncNow());
    });
    ref.onDispose(() {
      _changes?.cancel();
      _ticks?.cancel();
    });
    Future.microtask(_start);
    return HisabState.initial.copyWith(theme: ref.read(bootThemeProvider), lang: ref.read(bootLangProvider));
  }

  Future<void> _start() async {
    final online = ref.read(onlineProvider).value ?? false;
    if (!ref.mounted) return;
    state = state.copyWith(online: online);
    await _recompute();
    if (ref.mounted && state.online && state.authed) await syncNow();
  }

  Future<void> _recompute() async {
    final generation = ++_generation;
    final store = ref.read(localStoreProvider);
    final SessionRow? session;
    final SettingsRow settings;
    final LocalSnapshot snap;
    final int pending;
    final int pendingPhotos;
    try {
      session = await store.session();
      settings = await store.settings();
      snap = await store.snapshot();
      pending = await store.countPending();
      pendingPhotos = await store.countPendingPhotos();
    } catch (e, st) {
      // After dispose (app closing) the database may already be shut; anything else is real.
      if (ref.mounted) Zone.current.handleUncaughtError(e, st);
      return;
    }
    if (!ref.mounted || generation != _generation) return;
    final raw = settings.cacheJson;
    final cache = raw == null || raw.isEmpty ? null : LedgerCache.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final view = mergeLedger(cache, snap);
    final wasAuthed = state.authed;
    final shop = session?.shopName.isNotEmpty == true
        ? session!.shopName
        : settings.shopName.isNotEmpty
            ? settings.shopName
            : storedShopDefault;
    state = state.copyWith(
      ready: true,
      authed: session != null,
      role: session?.role,
      userName: session?.name ?? '',
      shopName: shop,
      digits: settings.digits == 'en' ? Digits.en : Digits.bn,
      theme: settings.theme,
      lang: langOf(settings.lang, settings.digits == 'en' ? Digits.en : Digits.bn),
      configured: view.configured || settings.configured,
      settings: settings,
      pending: pending,
      pendingPhotos: pendingPhotos,
      view: view,
    );
    // Logging in (session appears) syncs right away, as the web's effect on the token.
    if (!wasAuthed && state.authed && state.online && state.ready) unawaited(syncNow());
  }

  Future<void> _recount() async {
    if (!ref.mounted) return;
    final pending = await ref.read(localStoreProvider).countPending();
    if (ref.mounted) state = state.copyWith(pending: pending);
  }

  /// Web Provider.tsx `syncNow`.
  /// ভাষা: switches the texts and digits at once, saves the choice and sends it to the account (ADR-0026).
  Future<void> setLang(Lang lang) async {
    state = state.copyWith(lang: lang, digits: digitsOf(lang));
    await ref.read(localStoreProvider).chooseLang(lang);
    unawaited(ref.read(syncEngineProvider).pushLang());
  }

  /// থিম: recolours at once, then saves the choice on this phone (ADR-0025).
  Future<void> setTheme(String choice) async {
    state = state.copyWith(theme: choice);
    await ref.read(localStoreProvider).updateSettings(SettingsCompanion(theme: Value(choice)));
  }

  Future<void> syncNow() async {
    if (!state.online) {
      await _recount();
      if (ref.mounted) state = state.copyWith(serverOk: false);
      return;
    }
    try {
      final engine = ref.read(syncEngineProvider);
      final out = await engine.syncPending();
      if (!ref.mounted) return;
      state = state.copyWith(pending: out.pending);
      if (await ref.read(tokenStoreProvider).read() != null) await engine.refresh();
      if (ref.mounted) state = state.copyWith(serverOk: true);
    } catch (_) {
      if (!ref.mounted) return;
      await _recount();
      if (ref.mounted) state = state.copyWith(serverOk: false);
    }
    if (ref.mounted) await _recompute();
  }
}

final hisabControllerProvider = NotifierProvider<HisabController, HisabState>(HisabController.new);
