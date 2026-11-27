import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('filledTicks', () {
    test('hedefin yarısı → 30 çentik', () {
      expect(filledTicks(elapsedSeconds: 1350, targetMinutes: 45), 30);
    });
    test('hedefe ulaşınca 60', () {
      expect(filledTicks(elapsedSeconds: 2700, targetMinutes: 45), 60);
    });
    test('hedef aşılınca 60 ile sınırlı', () {
      expect(filledTicks(elapsedSeconds: 5400, targetMinutes: 45), 60);
    });
    test('hedef yoksa ya da 0 ise 0', () {
      expect(filledTicks(elapsedSeconds: 600, targetMinutes: null), 0);
      expect(filledTicks(elapsedSeconds: 600, targetMinutes: 0), 0);
    });
    test('başlangıçta 0', () {
      expect(filledTicks(elapsedSeconds: 0, targetMinutes: 45), 0);
    });
  });

  group('formatClock', () {
    test('1 saatten kısa → MM:SS', () {
      expect(formatClock(75), '01:15');
      expect(formatClock(0), '00:00');
      expect(formatClock(3599), '59:59');
    });
    test('1 saat ve üzeri → HH:MM:SS', () {
      expect(formatClock(3725), '01:02:05');
      expect(formatClock(3600), '01:00:00');
    });
    test('negatif değer 0 sayılır', () {
      expect(formatClock(-5), '00:00');
    });
  });
}
