import 'package:egitim_ussu_mobile/features/study/data/models/study_models.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/goals/goal_editor_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('günlük adım 5, 10–480 arası kırpılır', () {
    expect(GoalLimits.daily, (min: 10, max: 480, step: 5));
    expect(stepGoal(480, 5, GoalLimits.daily), 480);
    expect(stepGoal(10, -5, GoalLimits.daily), 10);
    expect(stepGoal(60, 5, GoalLimits.daily), 65);
    expect(stepGoal(60, -5, GoalLimits.daily), 55);
  });

  test('haftalık 60–3000 adım 30, net 1–120 adım 1', () {
    expect(GoalLimits.weekly, (min: 60, max: 3000, step: 30));
    expect(GoalLimits.net, (min: 1, max: 120, step: 1));
    expect(stepGoal(3000, 30, GoalLimits.weekly), 3000);
    expect(stepGoal(60, -30, GoalLimits.weekly), 60);
    expect(stepGoal(120, 1, GoalLimits.net), 120);
    expect(stepGoal(1, -1, GoalLimits.net), 1);
    expect(GoalLimits.weeklyDefault, 300);
    expect(GoalLimits.netDefault, 30);
  });

  test('aralık dışı kayıtlı değer düzenleyicide sınıra çekilir', () {
    expect(clampGoal(2, GoalLimits.daily), 10);
    expect(clampGoal(900, GoalLimits.daily), 480);
    expect(clampGoal(45, GoalLimits.weekly), 60);
  });

  test('seri ipucu gerçek eşiği kullanır', () {
    expect(streakMinutes(60, 60), 36);
    expect(streakMinutes(65, 75), 49);
    expect(streakMinutes(100, 100), 100);
    expect(streakMinutes(0, 60), 0);
  });

  test('hedef yanıtındaki seri eşiği okunur; yoksa 60', () {
    expect(
      StudyMappers.goal(<String, dynamic>{
        'dailyGoalMinutes': 60,
        'streakThresholdPercent': 75,
      })!.streakThresholdPercent,
      75,
    );
    expect(
      StudyMappers.goal(<String, dynamic>{
        'dailyGoalMinutes': 60,
      })!.streakThresholdPercent,
      60,
    );
    expect(const StudyGoal(dailyGoalMinutes: 30).streakThresholdPercent, 60);
  });
}
