import 'dart:async';
import 'dart:convert';
import 'dart:io';

class SseTransport {
  HttpClient? _client;
  StreamSubscription<String>? _subscription;

  Future<int> open(Uri url, String token, void Function(String) onLine) async {
    final client = _client = HttpClient();
    final request = await client.getUrl(url);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
    final response = await request.close();
    if (response.statusCode != 200) {
      await response.drain<void>();
      return response.statusCode;
    }
    final done = Completer<void>();
    _subscription =
        response.transform(utf8.decoder).transform(const LineSplitter()).listen(
              onLine,
              onError: done.completeError,
              onDone: done.complete,
              cancelOnError: true,
            );
    await done.future;
    return 200;
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _client?.close(force: true);
    _subscription = null;
    _client = null;
  }
}
