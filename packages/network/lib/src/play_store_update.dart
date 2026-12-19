import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api_config.dart';

typedef PlayStoreUpdate = ({String versionName, Uri storeUrl});

/// Checks public Android release metadata without attaching a user session.
Future<PlayStoreUpdate?> checkPlayStoreUpdate(
  ApiConfig Function() loadConfig,
) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;

  const timeout = Duration(seconds: 3);
  final cancel = CancelToken();
  Dio? dio;
  try {
    return await (() async {
      final installed = await PackageInfo.fromPlatform();
      final build = int.tryParse(installed.buildNumber);
      if (build == null || build <= 0 || cancel.isCancelled) return null;
      final config = loadConfig();
      dio = Dio(
        BaseOptions(
          baseUrl: config.baseUrl,
          followRedirects: false,
          responseType: ResponseType.json,
        ),
      );
      return await fetchPlayStoreUpdate(
        dio!,
        packageId: installed.packageName,
        installedVersionCode: build,
        cancelToken: cancel,
      );
    })()
        .timeout(timeout);
  } catch (_) {
    return null;
  } finally {
    cancel.cancel();
    dio?.close(force: true);
  }
}

@visibleForTesting
Future<PlayStoreUpdate?> fetchPlayStoreUpdate(
  Dio dio, {
  required String packageId,
  required int installedVersionCode,
  CancelToken? cancelToken,
}) async {
  final response = await dio.get<dynamic>(
    'app-config/android/${Uri.encodeComponent(packageId)}/',
    cancelToken: cancelToken,
    options: Options(
        validateStatus: (status) =>
            status == 200 || status == 204 || status == 404),
  );
  final data = response.data;
  if (response.statusCode != 200 || data is! Map) return null;
  final code = data['version_code'];
  final name = data['version_name'];
  final url = data['store_url'];
  if (data['package_id'] != packageId ||
      code is! int ||
      code <= installedVersionCode ||
      name is! String ||
      name.trim().isEmpty ||
      url is! String) {
    return null;
  }

  final store = Uri.tryParse(url);
  if (store == null ||
      store.scheme != 'https' ||
      store.authority != 'play.google.com' ||
      store.userInfo.isNotEmpty ||
      store.path != '/store/apps/details' ||
      store.queryParameters['id'] != packageId) {
    return null;
  }
  return (versionName: name, storeUrl: store);
}
