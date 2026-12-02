import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/features/study/data/repositories/study_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers.dart';

const _live = AppConfig(
  apiBaseUrl: 'https://test',
  appEnvironment: 'development',
  useMockFallback: false,
  mockFallbackFeatures: {},
);
const _mockCfg = AppConfig(
  apiBaseUrl: 'https://test',
  appEnvironment: 'development',
  useMockFallback: true,
  mockFallbackFeatures: {'study'},
);

Map<String, dynamic> _test(String id) => {
  'id': id,
  'subject': 'Türkçe',
  'testName': 'TYT Deneme 5',
  'testType': 'MockExam',
  'totalQuestions': 40,
  'correct': 32,
  'wrong': 5,
  'blank': 3,
  'net': 30.75,
  'takenOnUtc': '2026-11-28T10:00:00Z',
};

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final Object Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(respond(options)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(StudyRepositoryImpl, _Adapter) _make(
  Object Function(RequestOptions) respond, {
  AppConfig config = _live,
}) {
  final adapter = _Adapter(respond);
  final dio = Dio(BaseOptions(baseUrl: 'https://test'))
    ..httpClientAdapter = adapter;
  final api = ApiClient(dio: dio, tokenStorage: InMemoryTokenStorage());
  addTearDown(() {
    api.dispose();
    dio.close();
  });
  return (StudyRepositoryImpl(apiClient: api, config: config), adapter);
}

void main() {
  final taken = DateTime.utc(2026, 11, 28, 10);
  const section = MockExamSectionInput(
    subject: 'Türkçe',
    testName: 'TYT Deneme 5',
    totalQuestions: 40,
    correct: 32,
    wrong: 5,
    blank: 3,
    penaltyDivisor: 4,
  );

  test('createMockExam dogru uca POST eder ve yaniti esler', () async {
    final (repo, adapter) = _make(
      (_) => {
        'id': 'm1',
        'studentId': 's1',
        'examType': 'TYT',
        'takenOnUtc': '2026-11-28T10:00:00Z',
        'totalNet': 76.5,
        'estimatedRank': null,
        'subjects': [_test('t1')],
      },
    );
    final r = await repo.createMockExam(
      's1',
      examType: 'TYT',
      takenOnUtc: taken,
      sections: [section],
    );
    final req = adapter.requests.single;
    expect(req.method, 'POST');
    expect(req.path, '/api/study/students/s1/mock-exams');
    final body = req.data as Map<String, dynamic>;
    expect(body['examType'], 'TYT');
    expect(body['takenOnUtc'], taken.toIso8601String());
    expect(body['subjects'], [
      {
        'subject': 'Türkçe',
        'testName': 'TYT Deneme 5',
        'totalQuestions': 40,
        'correct': 32,
        'wrong': 5,
        'blank': 3,
        'penaltyDivisor': 4,
      },
    ]);
    expect(r.id, 'm1');
    expect(r.totalNet, 76.5);
    expect(r.takenOnUtc, taken);
    expect(r.sections.single.id, 't1');
    expect(r.sections.single.net, 30.75);
  });

  test('listMockExams examType ve limit sorgusuyla diziyi esler', () async {
    final (repo, adapter) = _make(
      (_) => [
        {
          'id': 'm1',
          'examType': 'TYT',
          'takenOnUtc': '2026-11-28T10:00:00Z',
          'totalNet': 76.5,
        },
      ],
    );
    final list = await repo.listMockExams('s1', examType: 'TYT', limit: 5);
    final req = adapter.requests.single;
    expect(req.method, 'GET');
    expect(req.path, '/api/study/students/s1/mock-exams');
    expect(req.queryParameters, {'examType': 'TYT', 'limit': 5});
    expect(list.single.id, 'm1');
    expect(list.single.examType, 'TYT');
    expect(list.single.totalNet, 76.5);
    expect(list.single.takenOnUtc, taken);
  });

  test('listRecentTests filtre sorgusu ve items esleme', () async {
    final (repo, adapter) = _make(
      (_) => {
        'items': [_test('t1'), _test('t2')],
        'nextCursor': null,
      },
    );
    final list = await repo.listRecentTests(
      's1',
      subject: 'Matematik',
      topic: 'Türev',
      limit: 20,
    );
    final req = adapter.requests.single;
    expect(req.path, '/api/study/students/s1/test-results');
    expect(req.queryParameters, {
      'subject': 'Matematik',
      'topic': 'Türev',
      'limit': 20,
    });
    expect(list.map((t) => t.id), ['t1', 't2']);
  });

  test('listRecentTests topic null ise sorguda yok', () async {
    final (repo, adapter) = _make((_) => {'items': [], 'nextCursor': null});
    await repo.listRecentTests('s1', subject: 'Matematik');
    expect(adapter.requests.single.queryParameters, {
      'subject': 'Matematik',
      'limit': 20,
    });
  });

  test('mock modunda ag cagirmadan makul deger doner', () async {
    final (repo, adapter) = _make((_) => {}, config: _mockCfg);
    final r = await repo.createMockExam(
      's1',
      examType: 'TYT',
      takenOnUtc: taken,
      sections: [section],
    );
    expect(r.sections.single.net, 30.75);
    expect(r.totalNet, 30.75);
    expect(await repo.listMockExams('s1'), isEmpty);
    expect(await repo.listRecentTests('s1'), isEmpty);
    expect(adapter.requests, isEmpty);
  });
}
