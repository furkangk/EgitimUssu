/// Hedefler sayfası (H1) düzenleyicisinin sınırları ve saf hesapları.
/// Arayüzden bağımsızdır; birim testleri `test/features/study/goals/`.
library;

/// Bir hedefin alt/üst sınırı ve −/+ adımı.
typedef GoalBounds = ({int min, int max, int step});

/// Hedeflerin sınırları ve düzenleyici açılış varsayılanları.
abstract final class GoalLimits {
  /// Günlük süre (dk): 10–480, adım 5.
  static const GoalBounds daily = (min: 10, max: 480, step: 5);

  /// Haftalık süre (dk): 60–3000, adım 30.
  static const GoalBounds weekly = (min: 60, max: 3000, step: 30);

  /// Deneme neti: 1–120, adım 1.
  static const GoalBounds net = (min: 1, max: 120, step: 1);

  /// Hiç günlük hedef yokken düzenleyicinin açıldığı değer.
  static const int dailyDefault = 60;

  /// Haftalık hedef yokken anahtar açılınca gelen değer.
  static const int weeklyDefault = 300;

  /// Net hedefi yokken anahtar açılınca gelen değer.
  static const int netDefault = 30;
}

/// [value]'ya [delta] ekler ve sonucu [bounds] aralığına kırpar.
int stepGoal(int value, int delta, GoalBounds bounds) =>
    clampGoal(value + delta, bounds);

/// Kayıtlı (eski istemcilerden gelmiş olabilecek) değeri aralığa çeker.
int clampGoal(int value, GoalBounds bounds) =>
    value.clamp(bounds.min, bounds.max);

/// Günün seriye sayılması için gereken en az dakika:
/// `ceil(günlük × eşik / 100)`. Tam sayı aritmetiği kayan nokta hatasını önler.
int streakMinutes(int dailyMinutes, int percent) {
  if (dailyMinutes <= 0 || percent <= 0) return 0;
  return (dailyMinutes * percent + 99) ~/ 100;
}

/// İlerleme çubuğu oranı (0..1); hedef yoksa 0.
double goalFraction(num current, num target) =>
    target <= 0 ? 0 : (current / target).clamp(0, 1).toDouble();
