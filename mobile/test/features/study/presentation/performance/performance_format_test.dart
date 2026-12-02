import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('perfNet Türkçede virgül, İngilizcede nokta kullanır', () {
    expect(perfNet('tr', 22.5), '22,5');
    expect(perfNet('en', 22.5), '22.5');
    expect(perfNet('tr', 26), '26');
    expect(perfNet('tr', 9.25), '9,25');
    expect(perfNet('tr_TR', 11.75), '11,75');
  });

  test('perfSignedNet işareti başa yazar', () {
    expect(perfSignedNet('tr', 3.5), '+3,5');
    expect(perfSignedNet('tr', -1), '−1');
    expect(perfSignedNet('en', -2.25), '−2.25');
    expect(perfSignedNet('tr', 0), '0');
  });
}
