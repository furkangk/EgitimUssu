import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:egitim_ussu_mobile/features/parent/data/repositories/parent_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Map<String, dynamic> _dashboard([Object? items]) => <String, dynamic>{
  'studentId': 's1',
  if (items != null) 'assignmentItems': items,
};

void main() {
  test('panel yanıtındaki ödev satırları alan alan eşlenir', () {
    final dashboard = ParentMappers.dashboard(
      _dashboard(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'a1',
          'title': 'Türev alıştırmaları',
          'description': '20 soru',
          'teacherName': 'Ayşe Kaya',
          'subject': 'Matematik',
          'createdOnUtc': '2026-11-20T09:00:00Z',
          'dueDateUtc': '2026-11-27T20:59:59Z',
          'status': 'Approved',
          'submittedOnUtc': '2026-11-24T18:10:00Z',
          'isLate': true,
          'score': 85,
          'gradedOnUtc': '2026-11-25T10:00:00Z',
          'teacherFeedback': 'Aferin',
        },
        <String, dynamic>{
          'id': 'a2',
          'title': 'Okuma',
          'createdOnUtc': '2026-11-21T09:00:00Z',
          'status': 'Pending',
        },
      ]),
    );

    expect(dashboard.assignmentItems, hasLength(2));
    final a = dashboard.assignmentItems.first;
    expect(a.id, 'a1');
    expect(a.title, 'Türev alıştırmaları');
    expect(a.description, '20 soru');
    expect(a.teacherName, 'Ayşe Kaya');
    expect(a.subject, 'Matematik');
    expect(a.createdOnUtc, DateTime.utc(2026, 11, 20, 9));
    expect(a.dueDateUtc, DateTime.utc(2026, 11, 27, 20, 59, 59));
    expect(a.status, 'Approved');
    expect(a.phase, ChildAssignmentPhase.approved);
    expect(a.submittedOnUtc, DateTime.utc(2026, 11, 24, 18, 10));
    expect(a.isLate, isTrue);
    expect(a.score, 85);
    expect(a.gradedOnUtc, DateTime.utc(2026, 11, 25, 10));
    expect(a.teacherFeedback, 'Aferin');
    final b = dashboard.assignmentItems.last;
    expect(b.teacherName, isNull);
    expect(b.dueDateUtc, isNull);
    expect(b.isLate, isFalse);
    expect(b.score, isNull);
  });

  test('alan yoksa boş liste', () {
    expect(ParentMappers.dashboard(_dashboard()).assignmentItems, isEmpty);
  });

  test('iptal, bilinmeyen durum ve okunamayan tarih atlanır', () {
    final dashboard = ParentMappers.dashboard(
      _dashboard(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'c',
          'title': 'İptal',
          'createdOnUtc': '2026-11-20T09:00:00Z',
          'status': 'Cancelled',
        },
        <String, dynamic>{
          'id': 'u',
          'title': 'Garip',
          'createdOnUtc': '2026-11-20T09:00:00Z',
          'status': 'Somewhere',
        },
        <String, dynamic>{
          'id': 'd',
          'title': 'Tarihsiz kayıt',
          'createdOnUtc': 'bozuk',
          'status': 'Pending',
        },
        <String, dynamic>{
          'id': 'ok',
          'title': 'Geçerli',
          'createdOnUtc': '2026-11-20T09:00:00Z',
          'status': 'InProgress',
        },
      ]),
    );
    expect(dashboard.assignmentItems.map((i) => i.id), <String>['ok']);
  });

  test('geliştirme demo panosu (mock) Ödevler için dolu satır taşır', () async {
    final dio = Dio();
    final client = ApiClient(dio: dio, tokenStorage: InMemoryTokenStorage());
    addTearDown(() {
      client.dispose();
      dio.close();
    });
    final repo = ParentRepositoryImpl(
      apiClient: client,
      config: AppConfig(
        apiBaseUrl: 'http://localhost',
        appEnvironment: 'development',
        useMockFallback: true,
        mockFallbackFeatures: <String>{'parent'},
      ),
    );

    final dashboard = await repo.getChildDashboard(
      parentUserId: 'p',
      studentId: 'mock-student-1',
    );

    expect(dashboard.assignmentItems, isNotEmpty);
    expect(
      dashboard.assignmentItems.map((i) => i.phase).toSet(),
      containsAll(<ChildAssignmentPhase>[
        ChildAssignmentPhase.todo,
        ChildAssignmentPhase.withTeacher,
        ChildAssignmentPhase.approved,
      ]),
    );
  });
}
