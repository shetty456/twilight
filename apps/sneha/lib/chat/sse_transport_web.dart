import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

class SseTransport {
  web.AbortController? _abort;

  Future<int> open(Uri url, String token, void Function(String) onLine) async {
    final abort = _abort = web.AbortController();
    final headers = web.Headers();
    headers.set('Authorization', 'Bearer $token');
    headers.set('Accept', 'text/event-stream');
    final response = await web.window
        .fetch(url.toString().toJS,
            web.RequestInit(headers: headers, signal: abort.signal))
        .toDart;
    if (response.status != 200) return response.status;
    final reader =
        response.body?.getReader() as web.ReadableStreamDefaultReader?;
    if (reader == null) return 200;
    final decoder = web.TextDecoder();
    var buffer = '';
    while (true) {
      final chunk = await reader.read().toDart;
      if (chunk.done) break;
      buffer += decoder.decode(
          chunk.value as JSUint8Array, web.TextDecodeOptions(stream: true));
      final lines = buffer.split('\n');
      buffer = lines.removeLast();
      for (final line in lines) {
        onLine(line.endsWith('\r') ? line.substring(0, line.length - 1) : line);
      }
    }
    buffer += decoder.decode();
    if (buffer.isNotEmpty) onLine(buffer);
    return 200;
  }

  Future<void> close() async {
    _abort?.abort();
    _abort = null;
  }
}
