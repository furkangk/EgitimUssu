import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  test(
    'storage read failure completes the request instead of hanging',
    () async {
      final client = ApiClient(dio: Dio(), tokenStorage: _BrokenStorage());
      addTearDown(client.dispose);
      await expectLater(
        client.get('/students').timeout(const Duration(seconds: 1)),
        throwsA(isA<ApiException>()),
      );
    },
  );
}

class _BrokenStorage extends InMemoryTokenStorage {
  @override
  Future<String?> readAccessToken() async =>
      throw StateError('Storage unavailable');
}
