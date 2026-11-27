/// Kronometre kadranı ve süre biçimi için saf hesaplar (K6).
library;

/// Kadranda doldurulacak çentik sayısı (0…60): geçen sürenin hedefe oranı × 60,
/// en yakın tama yuvarlanır ve 60 ile sınırlanır. Hedef yoksa (`null`) ya da
/// 0 ise kadran boş kalır.
int filledTicks({required int elapsedSeconds, required int? targetMinutes}) {
  if (targetMinutes == null || targetMinutes <= 0) return 0;
  final double ratio = elapsedSeconds / (targetMinutes * 60);
  return (ratio * 60).round().clamp(0, 60);
}

/// Saniyeyi saat biçimine çevirir: 1 saatten kısa `MM:SS`, aksi `HH:MM:SS`.
/// Negatif değer 0 sayılır.
String formatClock(int seconds) {
  final int s = seconds < 0 ? 0 : seconds;
  String two(int v) => v.toString().padLeft(2, '0');
  final int h = s ~/ 3600;
  final int m = (s % 3600) ~/ 60;
  final int sec = s % 60;
  return h > 0 ? '${two(h)}:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
}

/// Hedefin tamamlanan yüzdesi (0…100); hedef yoksa ya da 0 ise 0.
int targetPercent({required int elapsedSeconds, required int? targetMinutes}) {
  if (targetMinutes == null || targetMinutes <= 0) return 0;
  final double ratio = elapsedSeconds / (targetMinutes * 60);
  return (ratio.clamp(0.0, 1.0) * 100).round();
}
