import 'package:egitim_ussu_mobile/features/study/domain/exam_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> codes(String q) => searchExamGroups(q)
    .expand((g) => g.exams)
    .map((e) => e.code)
    .toList();

void main() {
  test('katalog 17 sinav, kodlar benzersiz', () {
    expect(kExamCatalog.length, 17);
    expect(kExamCatalog.map((e) => e.code).toSet().length, 17);
    expect(examByCode(kOtherExamCode), isNull);
  });

  test('toplam soru', () {
    expect(examByCode('TUS')!.totalQuestions, 200);
    expect(examByCode('TYT')!.totalQuestions, 120);
    expect(examByCode('LGS')!.totalQuestions, 90);
  });

  test('foldTr', () {
    expect(foldTr('YÖKDİL Işık çğüş'), 'yokdil isik cgus');
  });

  test('arama', () {
    final kpss = searchExamGroups('kpss');
    expect(kpss.length, 1);
    expect(kpss.single.exams.length, 3);
    expect(codes('yks'), ['TYT', 'AYT-SAY', 'AYT-EA', 'AYT-SOZ', 'YDT']);
    expect(codes('dil'), ['YDT', 'YDS', 'EYDS', 'YOKDIL']);
    expect(codes('msu'), ['MSU']);
    expect(codes('yökdil'), ['YOKDIL']);
    expect(codes('burs'), ['IOKBS']);
    expect(searchExamGroups('xyz'), isEmpty);
    expect(searchExamGroups('').length, 6);
  });
}
