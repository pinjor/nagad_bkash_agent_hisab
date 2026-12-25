import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One canned reply for `METHOD /path`.
class FakeReply {
  const FakeReply(this.status, [this.body = const {}]);
  final int status;
  final Object? body;
}

/// A Dio adapter that records requests and serves canned replies.
/// Unknown routes reply 404. A route mapped to `null` throws a connection error.
/// A [Uint8List] body is sent as raw image bytes.
class FakeHttp implements HttpClientAdapter {
  final Map<String, FakeReply?> routes = {};
  final List<RequestOptions> requests = [];
  int calls(String route) => requests.where((r) => '${r.method} ${r.path}' == route).length;

  /// Decoded JSON body of the last request to [route].
  Object? lastBody(String route) {
    final r = requests.lastWhere((r) => '${r.method} ${r.path}' == route);
    final data = r.data;
    return data is String ? jsonDecode(data) : data;
  }

  Duration delay = Duration.zero;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final key = '${options.method} ${options.path}';
    if (routes.containsKey(key) && routes[key] == null) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    final reply = routes[key] ?? const FakeReply(404, {'error': 'not_found'});
    final body = reply.body;
    if (body is Uint8List) {
      return ResponseBody.fromBytes(body, reply.status, headers: {
        Headers.contentTypeHeader: ['image/png'],
      });
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
