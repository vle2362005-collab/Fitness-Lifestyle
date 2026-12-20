import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';

enum DailyLoadStatus { overload, energyRisk, optimal, under, empty }

class ProgressBundle {
  const ProgressBundle({
    required this.workouts,
    this.profile,
    this.nutritionLogs = const [],
  });

  final List<WorkoutEntry> workouts;
  final Json? profile;
  final List<Json> nutritionLogs;
}

class DailyLoadEvaluation {
  const DailyLoadEvaluation({
    required this.dateKey,
    required this.hasProfile,
    required this.bmi,
    required this.bmiLabel,
    required this.tdee,
    required this.goalKey,
    required this.goalLabel,
    required this.targetBurnKcal,
    required this.maxSafeBurnKcal,
    required this.targetMinutes,
    required this.maxSafeMinutes,
    required this.targetReps,
    required this.burnedKcal,
    required this.durationMinutes,
    required this.reps,
    required this.sessionsCount,
    required this.avgAccuracy,
    required this.eatenKcal,
    required this.eatenProtein,
    required this.netKcal,
    required this.loadRatio,
    required this.overloadRatio,
    required this.percentOfTarget,
    required this.status,
    required this.isRedAlert,
    required this.badgeText,
    required this.headline,
    required this.detail,
    required this.recommendation,
    required this.energyBalanceNote,
    required this.missingBurnKcal,
    required this.missingMinutes,
    required this.excessBurnKcal,
  });

  final String dateKey;
  final bool hasProfile;
  final double bmi;
  final String bmiLabel;
  final int tdee;
  final String goalKey; // weightLoss | maintenance | muscleGain
  final String goalLabel;
  final int targetBurnKcal;
  final int maxSafeBurnKcal;
  final int targetMinutes;
  final int maxSafeMinutes;
  final int targetReps;
  final int burnedKcal;
  final double durationMinutes;
  final int reps;
  final int sessionsCount;
  final int avgAccuracy;
  final int eatenKcal;
  final int eatenProtein;
  final int netKcal;
  final double loadRatio;
  final double overloadRatio;
  final int percentOfTarget;
  final DailyLoadStatus status;
  final bool isRedAlert;
  final String badgeText;
  final String headline;
  final String detail;
  final String recommendation;
  final String energyBalanceNote;
  final int missingBurnKcal;
  final int missingMinutes;
  final int excessBurnKcal;
}

class TimelineDay {
  const TimelineDay({
    required this.dateKey,
    required this.label,
    required this.burnedKcal,
    required this.reps,
    required this.minutes,
    required this.accuracy,
    required this.sessions,
    required this.eatenKcal,
    required this.targetTdee,
  });

  final String dateKey;
  final String label;
  final int burnedKcal;
  final int reps;
  final int minutes;
  final int accuracy;
  final int sessions;
  final int eatenKcal;
  final int targetTdee;
}

class MuscleBalanceItem {
  const MuscleBalanceItem({
    required this.key,
    required this.label,
    required this.sessions,
    required this.reps,
    required this.sharePct,
  });

  final String key;
  final String label;
  final int sessions;
  final int reps;
  final int sharePct;
}

class OverallTransformation {
  const OverallTransformation({
    required this.timeline14,
    required this.timeline7,
    required this.streakDays,
    required this.activeDays14,
    required this.totalBurn14,
    required this.totalReps14,
    required this.totalMinutes14,
    required this.avgAccuracy14,
    required this.repsDeltaPct,
    required this.burnDeltaPct,
    required this.accuracyDeltaPts,
    required this.avgEaten7,
    required this.avgBurn7,
    required this.nutritionLoggedDays7,
    required this.muscleBalance,
    required this.strongestMuscle,
    required this.neglectedMuscles,
    required this.motivationHeadline,
    required this.motivationSub,
    required this.eatingTrainingInsight,
    required this.consistencyScore,
  });

  final List<TimelineDay> timeline14;
  final List<TimelineDay> timeline7;
  final int streakDays;
  final int activeDays14;
  final int totalBurn14;
  final int totalReps14;
  final int totalMinutes14;
  final int avgAccuracy14;
  final int repsDeltaPct;
  final int burnDeltaPct;
  final int accuracyDeltaPts;
  final int avgEaten7;
  final int avgBurn7;
  final int nutritionLoggedDays7;
  final List<MuscleBalanceItem> muscleBalance;
  final MuscleBalanceItem? strongestMuscle;
  final List<MuscleBalanceItem> neglectedMuscles;
  final String motivationHeadline;
  final String motivationSub;
  final String eatingTrainingInsight;
  final int consistencyScore;
}

String formatDateKey(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

String shortDateLabel(String key) {
  final parts = key.split('-');
  return parts.length == 3 ? '${parts[2]}/${parts[1]}' : key;
}

String parseLogDateKey(Object? raw) {
  if (raw is DateTime) return formatDateKey(raw);
  final s = (raw ?? '').toString().trim();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return s;
  final parsed = utcDate(s) ?? DateTime.tryParse(s);
  if (parsed != null) return formatDateKey(parsed);
  return s.length >= 10 ? s.substring(0, 10) : formatDateKey(DateTime.now());
}

String normalizeGoalKey(Object? value) {
  if (value is num) {
    if (value == 0) return 'weightLoss';
    if (value == 2) return 'muscleGain';
    return 'maintenance';
  }
  final s = (value ?? '').toString().toLowerCase();
  if (s.contains('loss') || s == '0') return 'weightLoss';
  if (s.contains('gain') || s == '2') return 'muscleGain';
  return 'maintenance';
}

String goalLabelVi(String key) => switch (key) {
  'weightLoss' => 'Giảm mỡ',
  'muscleGain' => 'Tăng cơ',
  _ => 'Duy trì',
};

String bmiLabelVi(double bmi) {
  if (bmi <= 0) return 'Chưa đo';
  if (bmi < 18.5) return 'Thiếu cân';
  if (bmi < 23) return 'Cân đối';
  if (bmi < 25) return 'Thừa cân nhẹ';
  if (bmi < 30) return 'Thừa cân';
  return 'Béo phì';
}

String inferMuscleKey(String exerciseName) {
  final n = exerciseName.toLowerCase();
  if (n.contains('squat') || n.contains('đứng lên') || n.contains('nâng hông') || n.contains('lunge')) return 'Legs';
  if (n.contains('push') || n.contains('chống đẩy') || n.contains('ngực')) return 'Chest';
  if (n.contains('bird') || n.contains('prone') || n.contains('lưng')) return 'Back';
  if (n.contains('vai') || n.contains('nâng tay') || n.contains('trượt tay')) return 'Shoulders';
  if (n.contains('cuốn tay') || n.contains('duỗi tay') || n.contains('tay')) return 'Arms';
  return 'Abs';
}

const _muscleDefs = <(String, String)>[
  ('Legs', 'Chân & Mông'),
  ('Chest', 'Ngực'),
  ('Back', 'Lưng'),
  ('Shoulders', 'Vai'),
  ('Arms', 'Tay'),
  ('Abs', 'Bụng & Core'),
];

DailyLoadEvaluation evaluateDailyLoad({
  required String dateKey,
  required Json? profile,
  required List<WorkoutEntry> dayWorkouts,
  required List<Json> dayNutrition,
}) {
  final rawBmi = (profile?['bmi'] as num?)?.toDouble() ?? 0;
  final rawTdee = (profile?['tdee'] as num?)?.toDouble() ?? 0;
  final hasProfile = rawBmi > 0 && rawTdee > 0;
  final bmi = hasProfile ? rawBmi : 21.5;
  final tdee = hasProfile ? rawTdee.round() : 2000;
  final goalKey = normalizeGoalKey(profile?['goal']);
  final goalLabel = goalLabelVi(goalKey);
  final bmiLabel = hasProfile ? bmiLabelVi(bmi) : 'Mặc định';

  var targetBurnKcal = math.max(150, (tdee * 0.12).round());
  var maxSafeBurnKcal = math.max(360, (tdee * 0.26).round());
  var targetMinutes = 25;
  var maxSafeMinutes = 65;
  var targetReps = 90;
  var maxSafeReps = 260;

  if (goalKey == 'weightLoss') {
    targetBurnKcal = math.max(190, (tdee * (bmi >= 25 ? 0.15 : 0.14)).round());
    maxSafeBurnKcal = math.max(420, (tdee * (bmi >= 28 ? 0.25 : 0.30)).round());
    targetMinutes = bmi >= 28 ? 28 : 32;
    maxSafeMinutes = bmi >= 28 ? 60 : 75;
    targetReps = 115;
    maxSafeReps = bmi >= 28 ? 240 : 300;
  } else if (goalKey == 'muscleGain') {
    targetBurnKcal = math.max(140, (tdee * (bmi < 18.5 ? 0.095 : 0.11)).round());
    maxSafeBurnKcal = math.max(300, (tdee * (bmi < 18.5 ? 0.19 : 0.24)).round());
    targetMinutes = bmi < 18.5 ? 25 : 32;
    maxSafeMinutes = bmi < 18.5 ? 55 : 70;
    targetReps = 95;
    maxSafeReps = bmi < 18.5 ? 210 : 260;
  } else if (bmi < 18.5) {
    targetBurnKcal = math.max(130, (tdee * 0.10).round());
    maxSafeBurnKcal = math.max(280, (tdee * 0.20).round());
    targetMinutes = 22;
    maxSafeMinutes = 55;
  } else if (bmi >= 25) {
    targetBurnKcal = math.max(175, (tdee * 0.135).round());
    maxSafeBurnKcal = math.max(380, (tdee * 0.26).round());
    targetMinutes = 28;
    maxSafeMinutes = 65;
  }

  final burnedKcal = dayWorkouts.fold<double>(0, (s, w) => s + w.calories).round();
  final totalSeconds = dayWorkouts.fold<int>(0, (s, w) => s + w.seconds);
  final durationMinutes = totalSeconds / 60.0;
  final reps = dayWorkouts.fold<int>(0, (s, w) => s + w.reps);
  final sessionsCount = dayWorkouts.length;
  final scored = dayWorkouts.where((w) => w.accuracy > 0).toList();
  final avgAccuracy = scored.isEmpty
      ? 0
      : (scored.fold<double>(0, (s, w) => s + w.accuracy) / scored.length).round();

  final eatenKcal = dayNutrition.fold<double>(0, (s, n) => s + ((n['calories'] as num?)?.toDouble() ?? 0)).round();
  final eatenProtein = dayNutrition.fold<double>(0, (s, n) => s + ((n['protein'] as num?)?.toDouble() ?? 0)).round();
  final netKcal = eatenKcal - burnedKcal;

  final burnRatio = burnedKcal / math.max(1, targetBurnKcal);
  final timeRatio = durationMinutes / math.max(1, targetMinutes);
  final repsRatio = reps / math.max(1, targetReps);
  final loadRatio = sessionsCount == 0
      ? 0.0
      : math.max(burnRatio, math.max(timeRatio * 0.85, repsRatio * 0.78));
  final overloadRatio = math.max(
    burnedKcal / math.max(1, maxSafeBurnKcal),
    math.max(durationMinutes / math.max(1, maxSafeMinutes), reps / math.max(1, maxSafeReps)),
  );
  final percentOfTarget = (loadRatio * 100).round();

  final missingBurnKcal = math.max(0, targetBurnKcal - burnedKcal);
  final missingMinutes = math.max(0, (targetMinutes - durationMinutes).ceil());
  final excessBurnKcal = math.max(0, burnedKcal - maxSafeBurnKcal);

  var status = DailyLoadStatus.empty;
  var isRedAlert = false;
  var badgeText = 'Chưa tập';
  var headline = 'Chưa có buổi tập trong ngày này';
  var detail = 'Theo BMI ${bmi.toStringAsFixed(1)} ($bmiLabel), TDEE $tdee kcal và mục tiêu $goalLabel, gợi ý đốt ~$targetBurnKcal kcal (~$targetMinutes phút).';
  var recommendation = 'Hoàn thành 1 phiên tập ngắn 10–15 phút cùng AI Coach để giữ nhịp trao đổi chất.';

  final hasOverload = sessionsCount > 0 && (overloadRatio > 1.0 || sessionsCount >= 6);
  final hasMuscleUnderFuel = sessionsCount > 0 &&
      eatenKcal > 0 &&
      ((goalKey == 'muscleGain' && netKcal < tdee * 0.78) ||
          (bmi < 18.5 && loadRatio >= 0.7 && eatenKcal < tdee * 0.78));
  final hasWeightLossOvereat =
      sessionsCount > 0 && eatenKcal > 0 && goalKey == 'weightLoss' && netKcal > tdee * 1.15;

  if (hasOverload) {
    status = DailyLoadStatus.overload;
    isRedAlert = true;
    badgeText = 'Quá tải';
    headline = 'Cảnh báo tập thừa tải trong ngày ($percentOfTarget%)';
    if (goalKey == 'muscleGain' && bmi < 18.5) {
      detail =
          'BMI ${bmi.toStringAsFixed(1)} (Thiếu cân) + Tăng cơ chỉ nên đốt <= $maxSafeBurnKcal kcal ($maxSafeMinutes phút). Đã tập $burnedKcal kcal · ${durationMinutes.round()}p · $reps reps dễ gây mất cơ.';
      recommendation = 'Dừng tập thêm hôm nay, nghỉ phục hồi và nạp thêm đạm + tinh bột.';
    } else if (goalKey == 'weightLoss' && bmi >= 25) {
      detail =
          'BMI ${bmi.toStringAsFixed(1)} ($bmiLabel) + Giảm mỡ có trần an toàn $maxSafeBurnKcal kcal ($maxSafeMinutes phút) để bảo vệ khớp. Đã tập $burnedKcal kcal · $reps reps.';
      recommendation = 'Giãn cơ nhẹ, uống đủ nước và chia bài sang ngày mai để tránh chấn thương.';
    } else {
      detail =
          'Khối lượng ($burnedKcal kcal · ${durationMinutes.round()}p · $reps reps) vượt ngưỡng an toàn $maxSafeBurnKcal kcal / ${maxSafeMinutes}p theo TDEE $tdee kcal ($goalLabel).';
      recommendation = 'Tránh tập nặng thêm hôm nay để cơ bắp kịp phục hồi và giữ chuẩn form.';
    }
  } else if (hasMuscleUnderFuel || hasWeightLossOvereat) {
    status = DailyLoadStatus.energyRisk;
    isRedAlert = true;
    if (hasMuscleUnderFuel) {
      badgeText = 'Thiếu nạp';
      headline = 'Cảnh báo tập nhiều nhưng nạp thiếu năng lượng';
      detail =
          'BMI ${bmi.toStringAsFixed(1)} · $goalLabel (TDEE $tdee kcal): đã đốt $burnedKcal kcal nhưng mới nạp $eatenKcal kcal (ròng $netKcal kcal), khó phục hồi cơ.';
      recommendation = 'Bổ sung thêm ~${math.max(200, tdee - netKcal)} kcal giàu đạm và carb tốt.';
    } else {
      badgeText = 'Dư năng lượng';
      headline = 'Lượng ăn vượt xa mức tập cho mục tiêu Giảm mỡ';
      detail = 'Đã đốt $burnedKcal kcal nhưng ăn $eatenKcal kcal (ròng $netKcal kcal vs TDEE $tdee kcal) ở mức BMI ${bmi.toStringAsFixed(1)}.';
      recommendation = 'Tiết chế tinh bột & dầu mỡ bữa còn lại thay vì tập bù quá sức.';
    }
  } else if (sessionsCount > 0 && loadRatio >= 0.8) {
    status = DailyLoadStatus.optimal;
    isRedAlert = false;
    badgeText = 'Đủ chuẩn';
    headline = 'Khối lượng tập hôm nay đạt chuẩn ($percentOfTarget%)';
    detail =
        'Đạt $burnedKcal/$targetBurnKcal kcal · ${durationMinutes.round()}p · $reps reps — phù hợp BMI ${bmi.toStringAsFixed(1)}, TDEE $tdee kcal ($goalLabel).';
    recommendation = avgAccuracy >= 85
        ? 'Kỹ thuật rất tốt! Ngủ đủ giấc và giữ khẩu phần sát TDEE để thấy rõ vóc dáng thay đổi.'
        : 'Khối lượng đủ chuẩn, buổi tới tập chậm lại để đưa điểm form lên >= 85%.';
  } else if (sessionsCount > 0) {
    status = DailyLoadStatus.under;
    isRedAlert = loadRatio < 0.35;
    badgeText = isRedAlert ? 'Thiếu nhiều' : 'Chưa đủ';
    headline = 'Còn thiếu ~$missingBurnKcal kcal (~$missingMinutes phút tập)';
    detail =
        'Mới đạt $percentOfTarget% chỉ tiêu ngày ($burnedKcal/$targetBurnKcal kcal · $reps reps) theo BMI ${bmi.toStringAsFixed(1)}, TDEE $tdee kcal ($goalLabel).';
    recommendation = 'Thêm 1–2 bài tập nhóm cơ khác trong ~${math.max(5, missingMinutes)} phút để hoàn thành trọn vẹn.';
  }

  String energyBalanceNote;
  if (eatenKcal == 0) {
    energyBalanceNote = 'Chưa có bữa ăn ngày ${shortDateLabel(dateKey)}. Ghi nhật ký ăn uống để đối chiếu với TDEE $tdee kcal.';
  } else {
    final diff = netKcal - tdee;
    if (goalKey == 'weightLoss') {
      energyBalanceNote = diff <= 0
          ? 'Ăn $eatenKcal − Tập $burnedKcal = ròng $netKcal kcal (thâm hụt ${diff.abs()} kcal vs TDEE) → Đúng hướng Giảm mỡ.'
          : 'Ăn $eatenKcal − Tập $burnedKcal = ròng $netKcal kcal (dư +$diff kcal vs TDEE) → Nên giảm nhẹ khẩu phần.';
    } else if (goalKey == 'muscleGain') {
      energyBalanceNote = diff >= -100
          ? 'Ăn $eatenKcal − Tập $burnedKcal = ròng $netKcal kcal → Đủ năng lượng nuôi cơ.'
          : 'Ăn $eatenKcal − Tập $burnedKcal = ròng $netKcal kcal (thiếu ${diff.abs()} kcal vs TDEE) → Nạp thêm đạm & carb.';
    } else {
      energyBalanceNote = 'Ăn $eatenKcal − Tập $burnedKcal = ròng $netKcal kcal (${diff >= 0 ? '+$diff' : diff} kcal so với TDEE $tdee kcal).';
    }
  }

  return DailyLoadEvaluation(
    dateKey: dateKey,
    hasProfile: hasProfile,
    bmi: bmi,
    bmiLabel: bmiLabel,
    tdee: tdee,
    goalKey: goalKey,
    goalLabel: goalLabel,
    targetBurnKcal: targetBurnKcal,
    maxSafeBurnKcal: maxSafeBurnKcal,
    targetMinutes: targetMinutes,
    maxSafeMinutes: maxSafeMinutes,
    targetReps: targetReps,
    burnedKcal: burnedKcal,
    durationMinutes: durationMinutes,
    reps: reps,
    sessionsCount: sessionsCount,
    avgAccuracy: avgAccuracy,
    eatenKcal: eatenKcal,
    eatenProtein: eatenProtein,
    netKcal: netKcal,
    loadRatio: loadRatio,
    overloadRatio: overloadRatio,
    percentOfTarget: percentOfTarget,
    status: status,
    isRedAlert: isRedAlert,
    badgeText: badgeText,
    headline: headline,
    detail: detail,
    recommendation: recommendation,
    energyBalanceNote: energyBalanceNote,
    missingBurnKcal: missingBurnKcal,
    missingMinutes: missingMinutes,
    excessBurnKcal: excessBurnKcal,
  );
}

OverallTransformation buildOverallTransformation({
  required List<WorkoutEntry> workouts,
  required List<Json> nutritionLogs,
  required Json? profile,
  DateTime? now,
}) {
  final todayDt = now ?? DateTime.now();
  final todayKey = formatDateKey(todayDt);
  final rawTdee = (profile?['tdee'] as num?)?.toDouble() ?? 0;
  final targetTdee = rawTdee > 0 ? rawTdee.round() : 2000;

  final wMap = <String, ({double burn, int reps, int sec, double accSum, int accCount, int sessions})>{};
  for (final w in workouts) {
    final key = formatDateKey(w.date ?? todayDt);
    final prev = wMap[key] ?? (burn: 0.0, reps: 0, sec: 0, accSum: 0.0, accCount: 0, sessions: 0);
    wMap[key] = (
      burn: prev.burn + w.calories,
      reps: prev.reps + w.reps,
      sec: prev.sec + w.seconds,
      accSum: prev.accSum + (w.accuracy > 0 ? w.accuracy : 0),
      accCount: prev.accCount + (w.accuracy > 0 ? 1 : 0),
      sessions: prev.sessions + 1,
    );
  }

  final nMap = <String, double>{};
  for (final n in nutritionLogs) {
    final key = parseLogDateKey(n['date'] ?? n['logDate']);
    nMap[key] = (nMap[key] ?? 0) + ((n['calories'] as num?)?.toDouble() ?? 0);
  }

  final timeline14 = <TimelineDay>[];
  for (var i = 13; i >= 0; i--) {
    final dt = DateTime(todayDt.year, todayDt.month, todayDt.day - i);
    final key = formatDateKey(dt);
    final w = wMap[key];
    final eaten = (nMap[key] ?? 0).round();
    timeline14.add(TimelineDay(
      dateKey: key,
      label: shortDateLabel(key),
      burnedKcal: (w?.burn ?? 0).round(),
      reps: w?.reps ?? 0,
      minutes: ((w?.sec ?? 0) / 60).round(),
      accuracy: (w != null && w.accCount > 0) ? (w.accSum / w.accCount).round() : 0,
      sessions: w?.sessions ?? 0,
      eatenKcal: eaten,
      targetTdee: targetTdee,
    ));
  }

  final timeline7 = timeline14.sublist(7);
  final prev7 = timeline14.sublist(0, 7);

  var streakDays = 0;
  var cursor = wMap.containsKey(todayKey)
      ? DateTime(todayDt.year, todayDt.month, todayDt.day)
      : DateTime(todayDt.year, todayDt.month, todayDt.day - 1);
  while (streakDays < 365) {
    final k = formatDateKey(cursor);
    if ((wMap[k]?.sessions ?? 0) > 0) {
      streakDays += 1;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    } else {
      break;
    }
  }

  final activeDays14 = timeline14.where((d) => d.sessions > 0).length;
  final totalBurn14 = timeline14.fold<int>(0, (s, d) => s + d.burnedKcal);
  final totalReps14 = timeline14.fold<int>(0, (s, d) => s + d.reps);
  final totalMinutes14 = timeline14.fold<int>(0, (s, d) => s + d.minutes);
  final accDays14 = timeline14.where((d) => d.accuracy > 0).toList();
  final avgAccuracy14 = accDays14.isEmpty
      ? 0
      : (accDays14.fold<int>(0, (s, d) => s + d.accuracy) / accDays14.length).round();

  final repsCurr7 = timeline7.fold<int>(0, (s, d) => s + d.reps);
  final repsPrev7 = prev7.fold<int>(0, (s, d) => s + d.reps);
  final repsDeltaPct = repsPrev7 > 0
      ? (((repsCurr7 - repsPrev7) / repsPrev7) * 100).round()
      : (repsCurr7 > 0 ? 100 : 0);

  final burnCurr7 = timeline7.fold<int>(0, (s, d) => s + d.burnedKcal);
  final burnPrev7 = prev7.fold<int>(0, (s, d) => s + d.burnedKcal);
  final burnDeltaPct = burnPrev7 > 0
      ? (((burnCurr7 - burnPrev7) / burnPrev7) * 100).round()
      : (burnCurr7 > 0 ? 100 : 0);

  final accCurr = timeline7.where((d) => d.accuracy > 0).toList();
  final accPrev = prev7.where((d) => d.accuracy > 0).toList();
  final avgAccCurr = accCurr.isEmpty ? 0 : (accCurr.fold<int>(0, (s, d) => s + d.accuracy) / accCurr.length).round();
  final avgAccPrev = accPrev.isEmpty ? 0 : (accPrev.fold<int>(0, (s, d) => s + d.accuracy) / accPrev.length).round();
  final accuracyDeltaPts = (avgAccCurr > 0 && avgAccPrev > 0) ? (avgAccCurr - avgAccPrev) : 0;

  final loggedNutri7 = timeline7.where((d) => d.eatenKcal > 0).toList();
  final nutritionLoggedDays7 = loggedNutri7.length;
  final avgEaten7 = nutritionLoggedDays7 == 0
      ? 0
      : (loggedNutri7.fold<int>(0, (s, d) => s + d.eatenKcal) / nutritionLoggedDays7).round();
  final avgBurn7 = (burnCurr7 / 7).round();

  final mCounts = <String, ({int sessions, int reps})>{
    for (final (k, _) in _muscleDefs) k: (sessions: 0, reps: 0),
  };
  for (final w in workouts) {
    final k = inferMuscleKey(w.name);
    final prev = mCounts[k] ?? (sessions: 0, reps: 0);
    mCounts[k] = (sessions: prev.sessions + 1, reps: prev.reps + w.reps);
  }
  final totalPool = math.max(1, workouts.length);
  final muscleBalance = [
    for (final (k, label) in _muscleDefs)
      MuscleBalanceItem(
        key: k,
        label: label,
        sessions: mCounts[k]!.sessions,
        reps: mCounts[k]!.reps,
        sharePct: workouts.isEmpty ? 0 : ((mCounts[k]!.sessions / totalPool) * 100).round(),
      ),
  ];

  final sortedMuscles = [...muscleBalance]..sort((a, b) => b.sessions.compareTo(a.sessions));
  final strongestMuscle = sortedMuscles.isNotEmpty && sortedMuscles.first.sessions > 0 ? sortedMuscles.first : null;
  final neglectedMuscles = muscleBalance.where((m) => m.sessions == 0).toList();

  final consistencyScore = math.min(
    100,
    ((activeDays14 / 10) * 55 + (avgAccuracy14 / 100) * 25 + (nutritionLoggedDays7 / 7) * 20).round(),
  );

  var motivationHeadline = 'Khởi động hành trình thay đổi vóc dáng';
  var motivationSub = 'Lưu buổi tập và ghi khẩu phần ăn hằng ngày để thấy biểu đồ chuyển mình rõ rệt.';
  if (streakDays >= 5) {
    motivationHeadline = 'Chuỗi $streakDays ngày liên tiếp cực ấn tượng!';
    motivationSub = '14 ngày qua: $totalReps14 reps hợp lệ · $totalBurn14 kcal · form TB $avgAccuracy14%. Tiếp tục giữ đà!';
  } else if (activeDays14 >= 4) {
    motivationHeadline = 'Nhịp độ ổn định — $activeDays14/14 ngày hoạt động';
    motivationSub = repsDeltaPct > 0
        ? 'Khối lượng reps tuần này tăng +$repsDeltaPct% so với tuần trước. Cơ thể đang thích nghi tích cực!'
        : 'Đã tích lũy $totalReps14 reps và đốt $totalBurn14 kcal trong 2 tuần qua.';
  } else if (activeDays14 > 0) {
    motivationHeadline = 'Khởi đầu vững chắc — $totalReps14 reps hợp lệ';
    motivationSub = 'Điểm form TB $avgAccuracy14%. Duy trì 3–5 buổi/tuần kết hợp ăn đúng TDEE sẽ thấy rõ thay đổi.';
  }

  final goalKey = normalizeGoalKey(profile?['goal']);
  String eatingTrainingInsight;
  if (nutritionLoggedDays7 == 0) {
    eatingTrainingInsight = 'Chưa có nhật ký ăn uống 7 ngày qua. Ghi bữa ăn hằng ngày để so sánh Nạp vào vs Tập đốt vs TDEE $targetTdee kcal.';
  } else {
    final avgNet = avgEaten7 - avgBurn7;
    final diff = avgNet - targetTdee;
    if (goalKey == 'weightLoss') {
      eatingTrainingInsight = diff <= 0
          ? '7 ngày qua: Ăn TB $avgEaten7 kcal · Đốt $avgBurn7 kcal → Thâm hụt ${diff.abs()} kcal/ngày so với TDEE, thuận lợi Giảm mỡ.'
          : '7 ngày qua: Ăn TB $avgEaten7 kcal · Đốt $avgBurn7 kcal → Đang dư +$diff kcal/ngày so với TDEE. Nên tiết chế nhẹ bữa tối.';
    } else if (goalKey == 'muscleGain') {
      eatingTrainingInsight = diff >= -100
          ? '7 ngày qua: Ăn TB $avgEaten7 kcal kết hợp tập đốt $avgBurn7 kcal → Mức năng lượng phù hợp để phát triển cơ.'
          : '7 ngày qua: Ăn TB $avgEaten7 kcal còn thấp hơn TDEE $targetTdee kcal → Bổ sung thêm đạm và bữa phụ để tăng cơ nhanh hơn.';
    } else {
      eatingTrainingInsight = '7 ngày qua: Ăn TB $avgEaten7 kcal · Đốt $avgBurn7 kcal (ròng $avgNet vs TDEE $targetTdee kcal), duy trì vóc dáng cân bằng.';
    }
  }

  return OverallTransformation(
    timeline14: timeline14,
    timeline7: timeline7,
    streakDays: streakDays,
    activeDays14: activeDays14,
    totalBurn14: totalBurn14,
    totalReps14: totalReps14,
    totalMinutes14: totalMinutes14,
    avgAccuracy14: avgAccuracy14,
    repsDeltaPct: repsDeltaPct,
    burnDeltaPct: burnDeltaPct,
    accuracyDeltaPts: accuracyDeltaPts,
    avgEaten7: avgEaten7,
    avgBurn7: avgBurn7,
    nutritionLoggedDays7: nutritionLoggedDays7,
    muscleBalance: muscleBalance,
    strongestMuscle: strongestMuscle,
    neglectedMuscles: neglectedMuscles,
    motivationHeadline: motivationHeadline,
    motivationSub: motivationSub,
    eatingTrainingInsight: eatingTrainingInsight,
    consistencyScore: consistencyScore,
  );
}

// ======================= UI GRAPHICS WIDGETS =======================

class DailyTrainingGaugeCard extends StatelessWidget {
  const DailyTrainingGaugeCard({super.key, required this.eval});
  final DailyLoadEvaluation eval;

  @override
  Widget build(BuildContext context) {
    final accent = eval.isRedAlert
        ? const Color(0xffe5484d)
        : eval.status == DailyLoadStatus.optimal
            ? const Color(0xff4cc38a)
            : eval.status == DailyLoadStatus.under
                ? const Color(0xffd99b26)
                : const Color(0xff3b82f6);

    final bannerBg = eval.isRedAlert
        ? const Color(0x2be5484d)
        : eval.status == DailyLoadStatus.optimal
            ? const Color(0x1f4cc38a)
            : const Color(0x1fd99b26);

    final bannerBorder = eval.isRedAlert
        ? const Color(0x99e5484d)
        : eval.status == DailyLoadStatus.optimal
            ? const Color(0x664cc38a)
            : const Color(0x66d99b26);

    final energyMax = math.max(eval.tdee.toDouble(), math.max(eval.eatenKcal.toDouble(), 1500.0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Banner cảnh báo cá nhân hóa theo BMI, TDEE, mục tiêu
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(opacity: value, child: child),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bannerBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bannerBorder, width: eval.isRedAlert ? 1.5 : 1),
              boxShadow: eval.isRedAlert
                  ? const [BoxShadow(color: Color(0x33e5484d), blurRadius: 16)]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      eval.isRedAlert
                          ? Icons.warning_amber_rounded
                          : eval.status == DailyLoadStatus.optimal
                              ? Icons.check_circle_outline
                              : Icons.bolt_outlined,
                      color: accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        eval.headline,
                        style: TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          color: eval.isRedAlert ? const Color(0xffffb4b6) : const Color(0xfff2f6ff),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  eval.detail,
                  style: const TextStyle(color: Color(0xffd0d9ec), fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 5),
                Text(
                  'Gợi ý: ${eval.recommendation}',
                  style: TextStyle(
                    color: eval.isRedAlert ? const Color(0xfffca5a5) : const Color(0xff93c5fd),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Đồng hồ 270° + chỉ số khối lượng tập
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniTag('BMI ${eval.bmi.toStringAsFixed(1)} · ${eval.bmiLabel}'),
                    _miniTag('TDEE ${eval.tdee} kcal'),
                    _miniTag(eval.goalLabel, highlight: true),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 118,
                      height: 118,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: eval.loadRatio.clamp(0.0, 1.0).toDouble()),
                        duration: const Duration(milliseconds: 780),
                        curve: Curves.easeOutCubic,
                        builder: (context, animRatio, _) => CustomPaint(
                          painter: _DailyLoadGaugePainter(
                            ratio: animRatio,
                            accentColor: accent,
                            isOverload: eval.status == DailyLoadStatus.overload,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${eval.percentOfTarget}%',
                                  style: TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    color: accent,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                Text(
                                  eval.badgeText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Color(0xff8496b8), fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _metricLine('Đã đốt / Mục tiêu', '${eval.burnedKcal} / ${eval.targetBurnKcal} kcal', accent),
                          const SizedBox(height: 8),
                          _metricLine('Trần an toàn', '<= ${eval.maxSafeBurnKcal} kcal (${eval.maxSafeMinutes}p)', const Color(0xfff2f6ff)),
                          const SizedBox(height: 8),
                          _metricLine('Thời lượng · Reps', '${eval.durationMinutes.round()}p · ${eval.reps} rep', const Color(0xff93c5fd)),
                          const SizedBox(height: 8),
                          _metricLine('Độ chuẩn form', eval.avgAccuracy > 0 ? '${eval.avgAccuracy}%' : 'Chưa chấm',
                              eval.avgAccuracy >= 85 ? const Color(0xff4cc38a) : const Color(0xffb7c5de)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22),
                const Text(
                  'Cân bằng Ăn uống ↔ Tập luyện trong ngày',
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    color: Color(0xfff2f6ff),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                _animatedBar(
                  label: 'Nạp vào (Ăn uống)',
                  rightText: '${eval.eatenKcal} kcal · ${eval.eatenProtein}g đạm',
                  ratio: (eval.eatenKcal / energyMax).clamp(0.0, 1.0).toDouble(),
                  color: const Color(0xff3b82f6),
                ),
                const SizedBox(height: 8),
                _animatedBar(
                  label: 'Tiêu hao (Tập luyện)',
                  rightText: '${eval.burnedKcal} kcal',
                  ratio: (eval.burnedKcal / math.max(1, eval.maxSafeBurnKcal)).clamp(0.0, 1.0).toDouble(),
                  color: accent,
                ),
                const SizedBox(height: 8),
                Text(
                  eval.energyBalanceNote,
                  style: const TextStyle(color: Color(0xff8496b8), fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniTag(String text, {bool highlight = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: highlight ? const Color(0x243b82f6) : const Color(0xff060a14),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: highlight ? const Color(0x663b82f6) : const Color(0x2693c5fd)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 11,
        color: highlight ? const Color(0xff93c5fd) : const Color(0xffb7c5de),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );

  Widget _metricLine(String label, String value, Color valueColor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xff8496b8), fontSize: 11),
      ),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: valueColor,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );

  Widget _animatedBar({
    required String label,
    required String rightText,
    required double ratio,
    required Color color,
  }) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio),
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
        builder: (context, animValue, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xffb7c5de), fontSize: 12),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    rightText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      color: Color(0xfff2f6ff),
                      fontSize: 11.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: animValue,
                minHeight: 7,
                backgroundColor: const Color(0xff060a14),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      );
}

class _DailyLoadGaugePainter extends CustomPainter {
  const _DailyLoadGaugePainter({
    required this.ratio,
    required this.accentColor,
    required this.isOverload,
  });

  final double ratio;
  final Color accentColor;
  final bool isOverload;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const startAngle = math.pi * 0.75;
    const sweepTotal = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = const Color(0x2493c5fd)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final arcPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);
    if (ratio > 0.005) {
      canvas.drawArc(rect, startAngle, sweepTotal * ratio, false, arcPaint);
    }

    if (isOverload) {
      final outerPaint = Paint()
        ..color = const Color(0xbbe5484d)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + 8),
        startAngle,
        sweepTotal * 0.85,
        false,
        outerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DailyLoadGaugePainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isOverload != isOverload;
}

class TransformationHeroCard extends StatelessWidget {
  const TransformationHeroCard({
    super.key,
    required this.username,
    required this.avatarUrl,
    required this.overview,
    required this.dailyEval,
  });

  final String username;
  final String? avatarUrl;
  final OverallTransformation overview;
  final DailyLoadEvaluation dailyEval;

  @override
  Widget build(BuildContext context) {
    final resolved = FitnessApi.assetUrl(avatarUrl);
    final initials = username.trim().isEmpty
        ? 'FL'
        : username.trim().substring(0, math.min(2, username.trim().length)).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x3893c5fd)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x283b82f6), Color(0xee0f1626), Color(0x1e4cc38a)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x883b82f6), width: 2),
                  color: const Color(0xff060a14),
                ),
                clipBehavior: Clip.antiAlias,
                child: resolved != null
                    ? Image.network(
                        resolved,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              color: Color(0xff93c5fd),
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initials,
                          style: const TextStyle(
                            fontFamily: 'SpaceGrotesk',
                            color: Color(0xff93c5fd),
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0x28d99b26),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0x66d99b26)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department, size: 13, color: Color(0xfffcd34d)),
                              const SizedBox(width: 4),
                              Text(
                                'Chuỗi ${overview.streakDays} ngày',
                                style: const TextStyle(
                                  color: Color(0xfffcd34d),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0x223b82f6),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0x553b82f6)),
                          ),
                          child: Text(
                            'Đều đặn ${overview.consistencyScore}/100',
                            style: const TextStyle(
                              fontFamily: 'JetBrainsMono',
                              color: Color(0xff93c5fd),
                              fontSize: 11,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      overview.motivationHeadline,
                      style: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        color: Color(0xfff2f6ff),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            overview.motivationSub,
            style: const TextStyle(color: Color(0xffb7c5de), fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _deltaBox('Reps 7 ngày', _signedPct(overview.repsDeltaPct), overview.repsDeltaPct >= 0),
              const SizedBox(width: 8),
              _deltaBox('Đốt 7 ngày', _signedPct(overview.burnDeltaPct), overview.burnDeltaPct >= 0),
              const SizedBox(width: 8),
              _deltaBox('Form 7 ngày', _signedPct(overview.accuracyDeltaPts), overview.accuracyDeltaPts >= 0),
            ],
          ),
        ],
      ),
    );
  }

  String _signedPct(int v) => v > 0 ? '+$v%' : '$v%';

  Widget _deltaBox(String label, String value, bool positive) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x99060a14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x1f93c5fd)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xff8496b8), fontSize: 10.5),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                color: positive ? const Color(0xff4cc38a) : const Color(0xffd99b26),
                fontSize: 15,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class DualTrendChartCard extends StatelessWidget {
  const DualTrendChartCard({super.key, required this.days});
  final List<TimelineDay> days;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Biến chuyển 14 ngày: Đốt kcal & Chuẩn form (%)',
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                color: Color(0xfff2f6ff),
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Cột xanh dương: kcal tập mỗi ngày · Đường xanh ngọc: điểm tư thế AI Coach',
              style: TextStyle(color: Color(0xff8496b8), fontSize: 12),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 165,
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 780),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => CustomPaint(
                  painter: _DualTrendPainter(days: days, progress: progress),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  days.isNotEmpty ? days.first.label : '',
                  style: const TextStyle(fontFamily: 'JetBrainsMono', color: Color(0xff8496b8), fontSize: 10.5),
                ),
                Text(
                  days.length > 7 ? days[7].label : '',
                  style: const TextStyle(fontFamily: 'JetBrainsMono', color: Color(0xff8496b8), fontSize: 10.5),
                ),
                Text(
                  days.isNotEmpty ? days.last.label : '',
                  style: const TextStyle(fontFamily: 'JetBrainsMono', color: Color(0xff8496b8), fontSize: 10.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DualTrendPainter extends CustomPainter {
  const _DualTrendPainter({required this.days, required this.progress});
  final List<TimelineDay> days;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final maxBurn = math.max(100, days.fold<int>(0, (m, d) => math.max(m, d.burnedKcal))).toDouble();
    final chartH = size.height - 16;
    final slotW = size.width / days.length;

    final gridPaint = Paint()
      ..color = const Color(0x1a93c5fd)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = chartH * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Mốc chuẩn 85% form
    final refY = chartH * (1 - 0.85);
    final refPaint = Paint()
      ..color = const Color(0x554cc38a)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, refY), Offset(math.min(size.width, x + 4), refY), refPaint);
    }

    final barPaint = Paint()..color = const Color(0xff3b82f6);
    final linePath = Path();
    var hasStarted = false;
    final points = <Offset>[];

    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final cx = i * slotW + slotW / 2;
      final bw = math.max(4.0, slotW * 0.52);
      final bh = (d.burnedKcal / maxBurn).clamp(0.0, 1.0).toDouble() * chartH * progress;
      if (bh > 1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - bw / 2, chartH - bh, bw, bh),
            const Radius.circular(3),
          ),
          barPaint,
        );
      }
      if (d.accuracy > 0) {
        final py = chartH - (d.accuracy / 100.0).clamp(0.0, 1.0).toDouble() * chartH * progress;
        final pt = Offset(cx, py);
        points.add(pt);
        if (!hasStarted) {
          linePath.moveTo(pt.dx, pt.dy);
          hasStarted = true;
        } else {
          linePath.lineTo(pt.dx, pt.dy);
        }
      }
    }

    if (points.length >= 2) {
      final linePaint = Paint()
        ..color = const Color(0xff4cc38a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }
    final dotPaint = Paint()..color = const Color(0xff4cc38a);
    for (final pt in points) {
      canvas.drawCircle(pt, 3.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DualTrendPainter oldDelegate) =>
      oldDelegate.days != days || oldDelegate.progress != progress;
}

class EatingVsTrainingChartCard extends StatelessWidget {
  const EatingVsTrainingChartCard({
    super.key,
    required this.days7,
    required this.tdee,
    required this.insight,
  });

  final List<TimelineDay> days7;
  final int tdee;
  final String insight;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '7 ngày: Ăn uống vs Tập luyện (so với TDEE)',
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                color: Color(0xfff2f6ff),
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _legendDot(const Color(0xff3b82f6), 'Nạp vào'),
                _legendDot(const Color(0xff4cc38a), 'Tập đốt'),
                _legendDot(const Color(0xffd99b26), 'TDEE $tdee kcal'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 780),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => CustomPaint(
                  painter: _EatingTrainingPainter(days: days7, tdee: tdee, progress: progress),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final d in days7)
                  Expanded(
                    child: Text(
                      d.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        color: Color(0xff8496b8),
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xff060a14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0x1f93c5fd)),
              ),
              child: Text(
                insight,
                style: const TextStyle(color: Color(0xffb7c5de), fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Color(0xff8496b8), fontSize: 11.5)),
    ],
  );
}

class _EatingTrainingPainter extends CustomPainter {
  const _EatingTrainingPainter({required this.days, required this.tdee, required this.progress});
  final List<TimelineDay> days;
  final int tdee;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    var maxVal = math.max(tdee, 1200).toDouble();
    for (final d in days) {
      maxVal = math.max(maxVal, math.max(d.eatenKcal.toDouble(), d.burnedKcal.toDouble()));
    }
    maxVal *= 1.1;

    final chartH = size.height - 6;
    final slotW = size.width / days.length;

    final tdeeY = chartH - (tdee / maxVal).clamp(0.0, 1.0).toDouble() * chartH;
    final tdeePaint = Paint()
      ..color = const Color(0xbbd99b26)
      ..strokeWidth = 1.4;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, tdeeY), Offset(math.min(size.width, x + 5), tdeeY), tdeePaint);
    }

    final eatPaint = Paint()..color = const Color(0xff3b82f6);
    final burnPaint = Paint()..color = const Color(0xff4cc38a);

    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final x0 = i * slotW;
      final bw = math.max(5.0, (slotW - 10) / 2);
      final eh = (d.eatenKcal / maxVal).clamp(0.0, 1.0).toDouble() * chartH * progress;
      final bh = (d.burnedKcal / maxVal).clamp(0.0, 1.0).toDouble() * chartH * progress;
      if (eh > 1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x0 + 4, chartH - eh, bw, eh), const Radius.circular(3)),
          eatPaint,
        );
      }
      if (bh > 1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x0 + 4 + bw + 2, chartH - bh, bw, bh), const Radius.circular(3)),
          burnPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EatingTrainingPainter oldDelegate) =>
      oldDelegate.days != days || oldDelegate.tdee != tdee || oldDelegate.progress != progress;
}

class MuscleBalanceCard extends StatelessWidget {
  const MuscleBalanceCard({super.key, required this.overview});
  final OverallTransformation overview;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cân bằng 6 nhóm cơ',
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                color: Color(0xfff2f6ff),
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            for (final m in overview.muscleBalance)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: m.sessions > 0 ? const Color(0xfff2f6ff) : const Color(0xff8496b8),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${m.sessions} buổi · ${m.sharePct}%',
                          style: const TextStyle(
                            fontFamily: 'JetBrainsMono',
                            color: Color(0xff93c5fd),
                            fontSize: 11.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: (m.sharePct / 100.0).clamp(0.0, 1.0).toDouble()),
                      duration: const Duration(milliseconds: 620),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: m.sessions > 0 ? math.max(0.06, v) : 0,
                          minHeight: 6,
                          backgroundColor: const Color(0xff060a14),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            overview.strongestMuscle?.key == m.key
                                ? const Color(0xff4cc38a)
                                : const Color(0xff3b82f6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (overview.neglectedMuscles.isNotEmpty && overview.neglectedMuscles.length < 6)
              Text(
                'Gợi ý: Bổ sung thêm nhóm ${overview.neglectedMuscles.take(2).map((e) => e.label).join(', ')} để phát triển đồng đều.',
                style: const TextStyle(color: Color(0xff8496b8), fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
