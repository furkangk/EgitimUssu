import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/features/membership/data/repositories/membership_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// PL1 açığı (2026-12-03): `/me` denemenin kullanılıp kullanılmadığını taşır.
void main() {
  Map<String, dynamic> me({Object? hasUsedTrial}) => <String, dynamic>{
    'tier': 'Free',
    'effectiveUntilUtc': null,
    'planCode': null,
    'status': 'Expired',
    'entitlement': <String, dynamic>{
      'tier': 'Free',
      'maxStudents': 5,
      'canSeeAds': true,
    },
    if (hasUsedTrial != null) 'hasUsedTrial': hasUsedTrial,
  };

  test('/me hasUsedTrial okunur', () async {
    final repo = MembershipRepositoryImpl(
      apiClient: _Api(me(hasUsedTrial: true)),
    );
    expect((await repo.me()).hasUsedTrial, isTrue);
  });

  test('eski sunucu alanı göndermezse deneme kullanılmamış sayılır', () async {
    final repo = MembershipRepositoryImpl(apiClient: _Api(me()));
    expect((await repo.me()).hasUsedTrial, isFalse);
  });
}

class _Api extends ApiClient {
  _Api(this.body) : super(dio: Dio(), tokenStorage: InMemoryTokenStorage());

  final Map<String, dynamic> body;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async => body;
}
