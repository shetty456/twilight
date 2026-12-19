import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';

const _package = 'com.twilight.deeksha';
const _store = 'https://play.google.com/store/apps/details?id=$_package';

class _ReleaseAdapter implements HttpClientAdapter {
  _ReleaseAdapter(this.status, this.payload);

  final int status;
  final Object? payload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.uri.path, '/api/v1/app-config/android/$_package/');
    expect(options.headers['Authorization'], isNull);
    return ResponseBody.fromString(
      payload == null ? '' : jsonEncode(payload),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json']
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<PlayStoreUpdate?> check(int status, Object? payload) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'))
      ..httpClientAdapter = _ReleaseAdapter(status, payload);
    addTearDown(dio.close);
    return fetchPlayStoreUpdate(dio,
        packageId: _package, installedVersionCode: 9);
  }

  const release = {
    'package_id': _package,
    'version_code': 10,
    'version_name': '1.0.0',
    'store_url': _store,
  };

  test('offers strictly newer Play builds using the integer version code',
      () async {
    expect(await check(200, release),
        (versionName: '1.0.0', storeUrl: Uri.parse(_store)));
    expect(await check(200, {...release, 'version_code': 9}), isNull);
    expect(await check(200, {...release, 'version_code': 8}), isNull);
  });

  test('no release, unknown packages and invalid metadata do not prompt',
      () async {
    expect(await check(204, null), isNull);
    expect(await check(404, {'detail': 'Unknown package'}), isNull);
    expect(await check(200, {...release, 'version_code': '10'}), isNull);
    expect(await check(200, {...release, 'store_url': 'https://example.com'}),
        isNull);
    expect(await check(200, {...release, 'package_id': 'com.twilight.sri'}),
        isNull);
  });
}
