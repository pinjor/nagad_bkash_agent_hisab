import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/auth/token_store.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/providers.dart';

import 'fake_http.dart';

/// In-memory wiring of the whole core, with a fake server, controllable
/// connectivity and a manual sync ticker.
class Harness {
  Harness({bool online = true}) : _last = online;

  final db = AppDatabase.memory();
  final http = FakeHttp();
  final tokens = MemoryTokenStore();
  final _online = StreamController<bool>.broadcast();
  final ticks = StreamController<void>.broadcast();
  bool _last;

  void setOnline(bool v) {
    _last = v;
    _online.add(v);
  }

  List<Override> get overrides => [
        databaseProvider.overrideWithValue(db),
        tokenStoreProvider.overrideWithValue(tokens),
        dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'https://test.local'))..httpClientAdapter = http),
        onlineProvider.overrideWith((ref) async* {
          yield _last;
          yield* _online.stream;
        }),
        syncTicksProvider.overrideWith((ref) => ticks.stream),
      ];

  HisabApi apiFor(ProviderContainer c) => c.read(hisabApiProvider);

  Future<void> close() async {
    await _online.close();
    await ticks.close();
    await db.close();
  }
}

/// Polls until [test] holds (async DB work settles), up to [timeout].
Future<void> eventually(bool Function() test, {Duration timeout = const Duration(seconds: 3)}) async {
  final end = DateTime.now().add(timeout);
  while (!test()) {
    if (DateTime.now().isAfter(end)) throw StateError('condition not met in $timeout');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
