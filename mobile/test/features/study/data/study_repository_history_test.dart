import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/features/study/data/repositories/study_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers.dart';

Map<String, dynamic> _sessionJson(String id) => <String, dynamic>{
  'id': id,
  'studentId': 'st',
  'subject': 'Matematik',
  'topic': 'Türev',
  'status': 'Completed',
  'source': 'Stopwatch',
  'effectiveMinutes': 45,
  'breakMinutes': 5,
  'startedAtUtc': '2026-11-26T11:20:00Z',
  'endedAtUtc': '2026-11-26T12:10:00Z',
};

Map<String, dynamic> _testJson(Map<String, dynamic>? data) => <String, dynamic>{
  'id': 't1',
  'subject': data?['subject'] ?? 'Matematik',
  'topic': data?['topic'],
  'testName': data?['testName'],
  'testType': data?['testType'] ?? 'Topic',
  'totalQuestions': data?['totalQuestions'] ?? 20,
  'correct': data?['correct'] ?? 15,
  'wrong': data?['wrong'] ?? 4,
  'blank': data?['blank'] ?? 1,
  'net': 15.25,
  'durationMinutes': data?['durationMinutes'],
  'takenOnUtc': data?['takenOnUtc'] ?? '2026-11-24T18:00:00Z',
};

void main() {
  late _FakeApiClient api;
  late StudyRepositoryImpl repo;

  setUp(() {
    api = _FakeApiClient();
    repo = StudyRepositoryImpl(apiClient: api, config: _config);
  });

  test(
    'listSessionsBetween iki sayfayı birleştirir ve from/to gönderir',
    () async {
      api.getResponses = <Map<String, dynamic>>[
        <String, dynamic>{
          'items': <dynamic>[_sessionJson('a'), _sessionJson('b')],
          'nextCursor': 'c1',
        },
        <String, dynamic>{
          'items': <dynamic>[_sessionJson('c')],
          'nextCursor': null,
        },
      ];

      final List<StudySession> items = await repo.listSessionsBetween(
        'st',
        fromUtc: DateTime.utc(2026, 10, 31, 21),
        toUtc: DateTime.utc(2026, 11, 30, 21),
      );

      expect(items.map((StudySession s) => s.id), <String>['a', 'b', 'c']);
      expect(api.paths.first, '/api/study/students/st/sessions');
      expect(api.queries[0]['from'], '2026-10-31T21:00:00.000Z');
      expect(api.queries[0]['to'], '2026-11-30T21:00:00.000Z');
      expect(api.queries[0].containsKey('after'), isFalse);
      expect(api.queries[1]['after'], 'c1');
    },
  );

  test('editSession PUT gövdesi', () async {
    final StudySession s = await repo.editSession(
      's1',
      subject: 'Fizik',
      topic: 'Kuvvet',
      effectiveMinutes: 40,
    );

    expect(api.lastMethod, 'PUT');
    expect(api.lastPath, '/api/study/sessions/s1');
    expect(api.lastData, <String, dynamic>{
      'subject': 'Fizik',
      'topic': 'Kuvvet',
      'effectiveMinutes': 40,
      'personalNote': null,
    });
    expect(s.id, 's1');
  });

  test('editTest orijinal alanları korur, böleni göndermez', () async {
    final TestResult original = TestResult(
      id: 't1',
      subject: 'Matematik',
      topic: 'Türev',
      testType: 'Topic',
      totalQuestions: 20,
      correct: 15,
      wrong: 4,
      blank: 1,
      net: 14,
      durationMinutes: 25,
      takenOnUtc: DateTime.utc(2026, 11, 24, 18),
    );

    await repo.editTest(
      original,
      totalQuestions: 20,
      correct: 16,
      wrong: 3,
      blank: 1,
    );

    expect(api.lastMethod, 'PUT');
    expect(api.lastPath, '/api/study/test-results/t1');
    expect(api.lastData?['subject'], 'Matematik');
    expect(api.lastData?['topic'], 'Türev');
    expect(api.lastData?['testType'], 'Topic');
    expect(api.lastData?['testName'], isNull);
    expect(api.lastData?['penaltyDivisor'], isNull);
    expect(api.lastData?['durationMinutes'], 25);
    expect(api.lastData?['takenOnUtc'], '2026-11-24T18:00:00.000Z');
    expect(api.lastData?['correct'], 16);
    expect(api.lastData?['wrong'], 3);
    expect(api.lastData?['blank'], 1);
  });

  test('deleteSession ve deleteTest doğru yolu çağırır', () async {
    await repo.deleteSession('s9');
    expect(api.lastMethod, 'DELETE');
    expect(api.lastPath, '/api/study/sessions/s9');

    await repo.deleteTest('t9');
    expect(api.lastMethod, 'DELETE');
    expect(api.lastPath, '/api/study/test-results/t9');
  });
}

const AppConfig _config = AppConfig(
  apiBaseUrl: 'http://localhost',
  appEnvironment: 'test',
  useMockFallback: false,
  mockFallbackFeatures: <String>{},
);

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(dio: Dio(), tokenStorage: InMemoryTokenStorage());

  List<Map<String, dynamic>> getResponses = <Map<String, dynamic>>[];
  final List<String> paths = <String>[];
  final List<Map<String, dynamic>> queries = <Map<String, dynamic>>[];
  String? lastPath;
  String? lastMethod;
  Map<String, dynamic>? lastData;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    paths.add(path);
    queries.add(queryParameters ?? <String, dynamic>{});
    return getResponses.removeAt(0);
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    bool idempotent = false,
  }) async {
    lastMethod = 'PUT';
    lastPath = path;
    lastData = data;
    if (path.contains('/test-results/')) return _testJson(data);
    return <String, dynamic>{..._sessionJson(path.split('/').last), ...?data};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? data,
    bool idempotent = false,
  }) async {
    lastMethod = 'DELETE';
    lastPath = path;
    return <String, dynamic>{};
  }
}
