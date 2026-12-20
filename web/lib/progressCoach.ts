import type { Exercise, MedicalProfile, NutritionLog, WorkoutAnalysis, WorkoutSession } from "@/lib/types";

export type GoalKey = "weightLoss" | "maintenance" | "muscleGain";
export type DailyLoadStatus = "overload" | "energy_risk" | "optimal" | "under" | "empty";

export interface DailyWorkoutItem {
  id: string;
  exerciseId: number;
  exerciseName: string;
  category: string;
  durationMinutes: number;
  durationInSeconds: number;
  reps: number;
  sets: number;
  caloriesBurned: number;
  accuracyScore: number;
  timestamp: string;
  dateKey: string;
  source: "workout" | "analysis";
  feedback?: string | null;
}

export interface DailyLoadEvaluation {
  dateKey: string;
  hasProfile: boolean;
  bmi: number;
  bmiLabel: string;
  tdee: number;
  goalKey: GoalKey;
  goalLabel: string;
  targetBurnKcal: number;
  maxSafeBurnKcal: number;
  targetMinutes: number;
  maxSafeMinutes: number;
  targetReps: number;
  maxSafeReps: number;
  burnedKcal: number;
  durationMinutes: number;
  reps: number;
  sessionsCount: number;
  avgAccuracy: number;
  eatenKcal: number;
  eatenProtein: number;
  netKcal: number;
  loadRatio: number;
  overloadRatio: number;
  percentOfTarget: number;
  status: DailyLoadStatus;
  isRedAlert: boolean;
  badgeText: string;
  headline: string;
  detail: string;
  recommendation: string;
  energyBalanceNote: string;
  missingBurnKcal: number;
  missingMinutes: number;
  excessBurnKcal: number;
}

export interface TimelineDay {
  date: string;
  label: string;
  burnedKcal: number;
  reps: number;
  minutes: number;
  accuracy: number;
  sessions: number;
  eatenKcal: number;
  eatenProtein: number;
  targetTdee: number;
  netKcal: number;
}

export interface MuscleBalanceItem {
  key: string;
  label: string;
  sessions: number;
  reps: number;
  calories: number;
  sharePct: number;
}

export interface OverallTransformation {
  timeline14: TimelineDay[];
  timeline7: TimelineDay[];
  streakDays: number;
  activeDays14: number;
  totalBurn14: number;
  totalReps14: number;
  totalMinutes14: number;
  avgAccuracy14: number;
  repsDeltaPct: number;
  burnDeltaPct: number;
  accuracyDeltaPts: number;
  avgEaten7: number;
  avgBurn7: number;
  nutritionLoggedDays7: number;
  muscleBalance: MuscleBalanceItem[];
  strongestMuscle: MuscleBalanceItem | null;
  neglectedMuscles: MuscleBalanceItem[];
  motivationHeadline: string;
  motivationSub: string;
  eatingTrainingInsight: string;
  consistencyScore: number;
}

export const MUSCLE_GROUPS = [
  { key: "Legs", label: "Chân & Mông" },
  { key: "Chest", label: "Ngực" },
  { key: "Back", label: "Lưng" },
  { key: "Shoulders", label: "Vai" },
  { key: "Arms", label: "Tay" },
  { key: "Abs", label: "Bụng & Core" }
] as const;

export function localDateKey(input?: string | Date | null): string {
  if (!input) {
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}-${String(now.getDate()).padStart(2, "0")}`;
  }
  if (typeof input === "string") {
    const trimmed = input.trim();
    if (/^\d{4}-\d{2}-\d{2}$/.test(trimmed)) return trimmed;
    const parsed = new Date(trimmed);
    if (!Number.isNaN(parsed.getTime())) {
      return `${parsed.getFullYear()}-${String(parsed.getMonth() + 1).padStart(2, "0")}-${String(parsed.getDate()).padStart(2, "0")}`;
    }
    return trimmed.slice(0, 10);
  }
  return `${input.getFullYear()}-${String(input.getMonth() + 1).padStart(2, "0")}-${String(input.getDate()).padStart(2, "0")}`;
}

export function shiftDateKey(baseKey: string, deltaDays: number): string {
  const [y, m, d] = baseKey.split("-").map(Number);
  const dt = new Date(y, (m || 1) - 1, (d || 1) + deltaDays);
  return localDateKey(dt);
}

export function shortDateLabel(key: string): string {
  const parts = key.split("-");
  if (parts.length !== 3) return key;
  return `${parts[2]}/${parts[1]}`;
}

export function normalizeGoal(value: string | number | undefined | null): GoalKey {
  if (typeof value === "number") {
    if (value === 0) return "weightLoss";
    if (value === 2) return "muscleGain";
    return "maintenance";
  }
  const s = String(value || "").toLowerCase();
  if (s.includes("loss") || s === "0") return "weightLoss";
  if (s.includes("gain") || s === "2") return "muscleGain";
  return "maintenance";
}

export function goalLabelVi(goal: GoalKey): string {
  if (goal === "weightLoss") return "Giảm mỡ";
  if (goal === "muscleGain") return "Tăng cơ";
  return "Duy trì vóc dáng";
}

export function bmiCategoryLabel(bmi: number): string {
  if (!bmi || bmi <= 0) return "Chưa đo BMI";
  if (bmi < 18.5) return "Thiếu cân";
  if (bmi < 23) return "Cân đối";
  if (bmi < 25) return "Thừa cân nhẹ";
  if (bmi < 30) return "Thừa cân";
  return "Béo phì";
}

export function inferCategory(exerciseName: string, explicitCategory?: string | null): string {
  const raw = String(explicitCategory || "").trim();
  if (MUSCLE_GROUPS.some((g) => g.key.toLowerCase() === raw.toLowerCase())) {
    return MUSCLE_GROUPS.find((g) => g.key.toLowerCase() === raw.toLowerCase())!.key;
  }
  const name = exerciseName.toLowerCase();
  if (name.includes("squat") || name.includes("đứng lên") || name.includes("nâng hông") || name.includes("lunge")) return "Legs";
  if (name.includes("push") || name.includes("chống đẩy") || name.includes("ngực")) return "Chest";
  if (name.includes("bird") || name.includes("prone") || name.includes("lưng")) return "Back";
  if (name.includes("vai") || name.includes("nâng tay") || name.includes("trượt tay")) return "Shoulders";
  if (name.includes("cuốn tay") || name.includes("duỗi tay") || name.includes("tay")) return "Arms";
  return "Abs";
}

export function mergeActivityRecords(
  workouts: WorkoutSession[],
  analyses: WorkoutAnalysis[],
  exercises: Exercise[]
): DailyWorkoutItem[] {
  const exById = new Map<number, Exercise>();
  for (const ex of exercises) exById.set(ex.id, ex);

  const items: DailyWorkoutItem[] = [];
  for (const w of workouts) {
    const ex = exById.get(w.exerciseId);
    const name = w.exerciseName || ex?.name || `Bài tập #${w.exerciseId}`;
    const ts = w.date || w.performedAt || new Date().toISOString();
    const sec = Number(w.durationInSeconds || 0) || Math.round(Number(w.durationMinutes || 0) * 60);
    const mins = Number(w.durationMinutes || 0) || +(sec / 60).toFixed(1);
    items.push({
      id: `w-${w.id}`,
      exerciseId: w.exerciseId,
      exerciseName: name,
      category: inferCategory(name, ex?.category),
      durationMinutes: mins,
      durationInSeconds: sec,
      reps: Number(w.reps || 0),
      sets: Number(w.sets || 0) || Math.floor(Number(w.reps || 0) / 12),
      caloriesBurned: Number(w.caloriesBurned || 0),
      accuracyScore: Number(w.accuracyScore || 0),
      timestamp: ts,
      dateKey: localDateKey(ts),
      source: "workout"
    });
  }

  for (const a of analyses.filter((x) => !x.workoutSessionId)) {
    const ex = exById.get(a.exerciseId);
    const name = a.exerciseName || ex?.name || `Bài tập #${a.exerciseId}`;
    const ts = a.createdAt || new Date().toISOString();
    const sec = Number(a.durationInSeconds || 0);
    items.push({
      id: `a-${a.id}`,
      exerciseId: a.exerciseId,
      exerciseName: name,
      category: inferCategory(name, ex?.category),
      durationMinutes: +(sec / 60).toFixed(1),
      durationInSeconds: sec,
      reps: Number(a.totalReps || 0),
      sets: Number(a.totalSets || 0) || Math.floor(Number(a.totalReps || 0) / 12),
      caloriesBurned: Number(a.caloriesBurned || 0),
      accuracyScore: Number(a.accuracyScore || 0),
      timestamp: ts,
      dateKey: localDateKey(ts),
      source: "analysis",
      feedback: a.feedbackSummary
    });
  }

  return items.sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime());
}

export function evaluateDailyTrainingLoad(params: {
  dateKey: string;
  profile: MedicalProfile | null;
  dayWorkouts: DailyWorkoutItem[];
  dayNutrition: NutritionLog[];
}): DailyLoadEvaluation {
  const { dateKey, profile, dayWorkouts, dayNutrition } = params;
  const hasProfile = Boolean(profile && Number(profile.tdee) > 0 && Number(profile.bmi) > 0);
  const bmi = hasProfile ? Number(profile!.bmi) : 21.5;
  const tdee = hasProfile ? Math.round(Number(profile!.tdee)) : 2000;
  const goalKey = normalizeGoal(profile?.goal);
  const goalLabel = goalLabelVi(goalKey);
  const bmiLabel = hasProfile ? bmiCategoryLabel(bmi) : "Mặc định (chưa nhập hồ sơ)";

  // Compute personalized daily workout load bounds from BMI, TDEE & Goal
  let targetBurnKcal = Math.max(150, Math.round(tdee * 0.12));
  let maxSafeBurnKcal = Math.max(360, Math.round(tdee * 0.26));
  let targetMinutes = 25;
  let maxSafeMinutes = 65;
  let targetReps = 90;
  let maxSafeReps = 260;

  if (goalKey === "weightLoss") {
    targetBurnKcal = Math.max(190, Math.round(tdee * (bmi >= 25 ? 0.15 : 0.14)));
    maxSafeBurnKcal = Math.max(420, Math.round(tdee * (bmi >= 28 ? 0.25 : 0.30)));
    targetMinutes = bmi >= 28 ? 28 : 32;
    maxSafeMinutes = bmi >= 28 ? 60 : 75;
    targetReps = 115;
    maxSafeReps = bmi >= 28 ? 240 : 300;
  } else if (goalKey === "muscleGain") {
    targetBurnKcal = Math.max(140, Math.round(tdee * (bmi < 18.5 ? 0.095 : 0.11)));
    maxSafeBurnKcal = Math.max(300, Math.round(tdee * (bmi < 18.5 ? 0.19 : 0.24)));
    targetMinutes = bmi < 18.5 ? 25 : 32;
    maxSafeMinutes = bmi < 18.5 ? 55 : 70;
    targetReps = 95;
    maxSafeReps = bmi < 18.5 ? 210 : 260;
  } else if (bmi < 18.5) {
    targetBurnKcal = Math.max(130, Math.round(tdee * 0.10));
    maxSafeBurnKcal = Math.max(280, Math.round(tdee * 0.20));
    targetMinutes = 22;
    maxSafeMinutes = 55;
  } else if (bmi >= 25) {
    targetBurnKcal = Math.max(175, Math.round(tdee * 0.135));
    maxSafeBurnKcal = Math.max(380, Math.round(tdee * 0.26));
    targetMinutes = 28;
    maxSafeMinutes = 65;
  }

  const burnedKcal = Math.round(dayWorkouts.reduce((s, x) => s + Number(x.caloriesBurned || 0), 0));
  const totalSec = dayWorkouts.reduce((s, x) => s + Number(x.durationInSeconds || 0), 0);
  const durationMinutes = totalSec > 0 ? +(totalSec / 60).toFixed(1) : +dayWorkouts.reduce((s, x) => s + Number(x.durationMinutes || 0), 0).toFixed(1);
  const reps = dayWorkouts.reduce((s, x) => s + Number(x.reps || 0), 0);
  const sessionsCount = dayWorkouts.length;
  const scored = dayWorkouts.filter((x) => x.accuracyScore > 0);
  const avgAccuracy = scored.length ? Math.round(scored.reduce((s, x) => s + x.accuracyScore, 0) / scored.length) : 0;

  const eatenKcal = Math.round(dayNutrition.reduce((s, x) => s + Number(x.calories || 0), 0));
  const eatenProtein = Math.round(dayNutrition.reduce((s, x) => s + Number(x.protein || 0), 0));
  const netKcal = eatenKcal - burnedKcal;

  const burnRatio = burnedKcal / Math.max(1, targetBurnKcal);
  const timeRatio = durationMinutes / Math.max(1, targetMinutes);
  const repsRatio = reps / Math.max(1, targetReps);
  const loadRatio = sessionsCount === 0 ? 0 : Math.max(burnRatio, timeRatio * 0.85, repsRatio * 0.78);
  const overloadRatio = Math.max(
    burnedKcal / Math.max(1, maxSafeBurnKcal),
    durationMinutes / Math.max(1, maxSafeMinutes),
    reps / Math.max(1, maxSafeReps)
  );
  const percentOfTarget = Math.round(loadRatio * 100);

  const missingBurnKcal = Math.max(0, targetBurnKcal - burnedKcal);
  const missingMinutes = Math.max(0, Math.ceil(targetMinutes - durationMinutes));
  const excessBurnKcal = Math.max(0, burnedKcal - maxSafeBurnKcal);

  let status: DailyLoadStatus = "empty";
  let isRedAlert = false;
  let badgeText = "Chưa tập";
  let headline = "Chưa có buổi tập trong ngày này";
  let detail = `Dựa trên BMI ${bmi.toFixed(1)} (${bmiLabel}), TDEE ${tdee} kcal và mục tiêu ${goalLabel}, mức tập gợi ý là ${targetBurnKcal} kcal (~${targetMinutes} phút).`;
  let recommendation = "Bắt đầu 1 phiên tập ngắn 10–15 phút với AI Coach để giữ nhịp chuyển hóa và kéo dài chuỗi ngày tập.";

  const hasOverload = sessionsCount > 0 && (overloadRatio > 1.0 || sessionsCount >= 6);
  const hasMuscleUnderFuel =
    sessionsCount > 0 &&
    eatenKcal > 0 &&
    ((goalKey === "muscleGain" && netKcal < tdee * 0.78) || (bmi < 18.5 && loadRatio >= 0.7 && eatenKcal < tdee * 0.78));
  const hasWeightLossOvereat =
    sessionsCount > 0 && eatenKcal > 0 && goalKey === "weightLoss" && netKcal > tdee * 1.15;

  if (hasOverload) {
    status = "overload";
    isRedAlert = true;
    badgeText = "Cảnh báo quá tải";
    headline = `Cảnh báo tập thừa tải trong ngày (${percentOfTarget}% mục tiêu)`;
    if (goalKey === "muscleGain" && bmi < 18.5) {
      detail = `BMI ${bmi.toFixed(1)} (Thiếu cân) kết hợp mục tiêu Tăng cơ chỉ nên đốt tối đa ${maxSafeBurnKcal} kcal (${maxSafeMinutes} phút). Hôm nay bạn đã tập ${burnedKcal} kcal · ${Math.round(durationMinutes)} phút · ${reps} reps, dễ gây thâm hụt năng lượng và mất cơ.`;
      recommendation = "Dừng tăng thêm bài tập hôm nay, ưu tiên nghỉ ngơi và nạp thêm đạm + tinh bột để vượt TDEE.";
    } else if (goalKey === "weightLoss" && bmi >= 25) {
      detail = `BMI ${bmi.toFixed(1)} (${bmiLabel}) và mục tiêu Giảm mỡ có ngưỡng an toàn ${maxSafeBurnKcal} kcal (${maxSafeMinutes} phút) để bảo vệ khớp. Hôm nay đã đạt ${burnedKcal} kcal · ${Math.round(durationMinutes)} phút · ${reps} reps.`;
      recommendation = "Chuyển sang giãn cơ nhẹ, uống đủ nước và để cơ thể phục hồi trước buổi tập ngày mai.";
    } else {
      detail = `Khối lượng ngày (${burnedKcal} kcal · ${Math.round(durationMinutes)} phút · ${reps} reps) đã vượt trần phục hồi an toàn (${maxSafeBurnKcal} kcal / ${maxSafeMinutes} phút) tính theo TDEE ${tdee} kcal và mục tiêu ${goalLabel}.`;
      recommendation = "Tránh tập thêm cường độ cao hôm nay để phòng chấn thương và giữ độ chính xác tư thế ổn định.";
    }
  } else if (hasMuscleUnderFuel || hasWeightLossOvereat) {
    status = "energy_risk";
    isRedAlert = true;
    if (hasMuscleUnderFuel) {
      badgeText = "Cảnh báo lệch dinh dưỡng";
      headline = "Tập luyện tốt nhưng nạp năng lượng đang thiếu hụt lớn";
      detail = `Với BMI ${bmi.toFixed(1)} và mục tiêu ${goalLabel} (TDEE ${tdee} kcal), bạn đã đốt ${burnedKcal} kcal nhưng mới nạp ${eatenKcal} kcal (ròng ${netKcal} kcal) — dễ gây mệt mỏi và chậm phục hồi cơ.`;
      recommendation = `Bổ sung ngay thêm khoảng ${Math.max(200, Math.round(tdee - netKcal))} kcal giàu đạm và tinh bột tốt ở bữa kế tiếp.`;
    } else {
      badgeText = "Cảnh báo dư năng lượng";
      headline = "Lượng ăn đang vượt xa phần đã đốt cho mục tiêu Giảm mỡ";
      detail = `Bạn đã tập đốt ${burnedKcal} kcal nhưng nạp ${eatenKcal} kcal (ròng ${netKcal} kcal vs TDEE ${tdee} kcal), làm chậm hiệu quả giảm mỡ ở mức BMI ${bmi.toFixed(1)}.`;
      recommendation = "Tiết chế bữa còn lại, ưu tiên rau xanh & đạm nạc thay vì tập bù quá sức gây chấn thương.";
    }
  } else if (sessionsCount > 0 && loadRatio >= 0.8) {
    status = "optimal";
    isRedAlert = false;
    badgeText = "Đạt chuẩn tối ưu";
    headline = `Khối lượng tập hôm nay đạt chuẩn (${percentOfTarget}% mục tiêu)`;
    detail = `Hoàn thành ${burnedKcal}/${targetBurnKcal} kcal · ${Math.round(durationMinutes)} phút · ${reps} reps — khớp với vùng tối ưu cho BMI ${bmi.toFixed(1)}, TDEE ${tdee} kcal và mục tiêu ${goalLabel}.`;
    recommendation =
      avgAccuracy >= 85
        ? "Chất lượng form rất ổn định! Hãy kết hợp ngủ đủ giấc và giữ khẩu phần sát TDEE để thấy rõ kết quả."
        : "Khối lượng đã đủ chuẩn, buổi tới bạn chỉ cần tập chậm lại một nhịp để nâng điểm form lên trên 85%.";
  } else if (sessionsCount > 0) {
    status = "under";
    isRedAlert = loadRatio < 0.35;
    badgeText = isRedAlert ? "Còn thiếu nhiều" : "Chưa đủ mục tiêu";
    headline = `Khối lượng tập còn thiếu ${missingBurnKcal} kcal (~${missingMinutes} phút)`;
    detail = `Mới đạt ${percentOfTarget}% ngưỡng gợi ý ngày (${burnedKcal}/${targetBurnKcal} kcal · ${reps} reps) dựa trên BMI ${bmi.toFixed(1)}, TDEE ${tdee} kcal và mục tiêu ${goalLabel}.`;
    recommendation = `Thực hiện thêm 1–2 bài tập nhóm cơ khác trong khoảng ${Math.max(5, missingMinutes)} phút để hoàn thành trọn vẹn chỉ tiêu hôm nay.`;
  }

  let energyBalanceNote = "";
  if (eatenKcal === 0) {
    energyBalanceNote = `Chưa ghi nhận bữa ăn ngày ${shortDateLabel(dateKey)}. Ghi nhật ký ăn uống để đối chiếu Nạp vào vs Tiêu hao theo TDEE ${tdee} kcal.`;
  } else {
    const netDiff = netKcal - tdee;
    if (goalKey === "weightLoss") {
      energyBalanceNote =
        netDiff <= 0
          ? `Ăn ${eatenKcal} kcal − Tập ${burnedKcal} kcal = ròng ${netKcal} kcal (thâm hụt ${Math.abs(netDiff)} kcal so với TDEE ${tdee} kcal) → Đúng hướng Giảm mỡ.`
          : `Ăn ${eatenKcal} kcal − Tập ${burnedKcal} kcal = ròng ${netKcal} kcal (đang dư +${netDiff} kcal so với TDEE ${tdee} kcal) → Cần giảm nhẹ khẩu phần.`;
    } else if (goalKey === "muscleGain") {
      energyBalanceNote =
        netDiff >= -100
          ? `Ăn ${eatenKcal} kcal − Tập ${burnedKcal} kcal = ròng ${netKcal} kcal (${netDiff >= 0 ? `+${netDiff}` : netDiff} kcal so với TDEE ${tdee} kcal) → Đủ năng lượng nuôi cơ.`
          : `Ăn ${eatenKcal} kcal − Tập ${burnedKcal} kcal = ròng ${netKcal} kcal (thiếu ${Math.abs(netDiff)} kcal so với TDEE ${tdee} kcal) → Cần ăn thêm đạm & carb.`;
    } else {
      energyBalanceNote = `Ăn ${eatenKcal} kcal − Tập ${burnedKcal} kcal = ròng ${netKcal} kcal (${netDiff >= 0 ? `+${netDiff}` : netDiff} kcal so với mốc duy trì ${tdee} kcal).`;
    }
  }

  return {
    dateKey,
    hasProfile,
    bmi,
    bmiLabel,
    tdee,
    goalKey,
    goalLabel,
    targetBurnKcal,
    maxSafeBurnKcal,
    targetMinutes,
    maxSafeMinutes,
    targetReps,
    maxSafeReps,
    burnedKcal,
    durationMinutes,
    reps,
    sessionsCount,
    avgAccuracy,
    eatenKcal,
    eatenProtein,
    netKcal,
    loadRatio,
    overloadRatio,
    percentOfTarget,
    status,
    isRedAlert,
    badgeText,
    headline,
    detail,
    recommendation,
    energyBalanceNote,
    missingBurnKcal,
    missingMinutes,
    excessBurnKcal
  };
}

export function buildOverallTransformation(params: {
  allWorkouts: DailyWorkoutItem[];
  nutritionLogs: NutritionLog[];
  profile: MedicalProfile | null;
  todayKey?: string;
}): OverallTransformation {
  const { allWorkouts, nutritionLogs, profile } = params;
  const today = params.todayKey || localDateKey();
  const targetTdee = profile && Number(profile.tdee) > 0 ? Math.round(Number(profile.tdee)) : 2000;

  const workoutByDay = new Map<string, { burn: number; reps: number; minutes: number; accSum: number; accCount: number; sessions: number }>();
  for (const w of allWorkouts) {
    const cur = workoutByDay.get(w.dateKey) || { burn: 0, reps: 0, minutes: 0, accSum: 0, accCount: 0, sessions: 0 };
    cur.burn += Number(w.caloriesBurned || 0);
    cur.reps += Number(w.reps || 0);
    cur.minutes += Number(w.durationMinutes || 0);
    cur.sessions += 1;
    if (w.accuracyScore > 0) {
      cur.accSum += Number(w.accuracyScore);
      cur.accCount += 1;
    }
    workoutByDay.set(w.dateKey, cur);
  }

  const nutritionByDay = new Map<string, { kcal: number; protein: number }>();
  for (const n of nutritionLogs) {
    const key = localDateKey(n.date || n.logDate);
    const cur = nutritionByDay.get(key) || { kcal: 0, protein: 0 };
    cur.kcal += Number(n.calories || 0);
    cur.protein += Number(n.protein || 0);
    nutritionByDay.set(key, cur);
  }

  const timeline14: TimelineDay[] = [];
  for (let i = 13; i >= 0; i--) {
    const key = shiftDateKey(today, -i);
    const w = workoutByDay.get(key);
    const n = nutritionByDay.get(key);
    const burnedKcal = Math.round(w?.burn || 0);
    const eatenKcal = Math.round(n?.kcal || 0);
    timeline14.push({
      date: key,
      label: shortDateLabel(key),
      burnedKcal,
      reps: w?.reps || 0,
      minutes: Math.round(w?.minutes || 0),
      accuracy: w && w.accCount > 0 ? Math.round(w.accSum / w.accCount) : 0,
      sessions: w?.sessions || 0,
      eatenKcal,
      eatenProtein: Math.round(n?.protein || 0),
      targetTdee,
      netKcal: eatenKcal - burnedKcal
    });
  }

  const timeline7 = timeline14.slice(-7);
  const prev7 = timeline14.slice(0, 7);

  // Streak: count consecutive active workout days from today (or yesterday if today hasn't logged yet)
  let streakDays = 0;
  let cursor = workoutByDay.has(today) ? today : shiftDateKey(today, -1);
  while (workoutByDay.has(cursor) && (workoutByDay.get(cursor)!.sessions > 0)) {
    streakDays += 1;
    cursor = shiftDateKey(cursor, -1);
    if (streakDays >= 365) break;
  }

  const activeDays14 = timeline14.filter((d) => d.sessions > 0).length;
  const totalBurn14 = timeline14.reduce((s, d) => s + d.burnedKcal, 0);
  const totalReps14 = timeline14.reduce((s, d) => s + d.reps, 0);
  const totalMinutes14 = timeline14.reduce((s, d) => s + d.minutes, 0);
  const accDays14 = timeline14.filter((d) => d.accuracy > 0);
  const avgAccuracy14 = accDays14.length
    ? Math.round(accDays14.reduce((s, d) => s + d.accuracy, 0) / accDays14.length)
    : 0;

  const repsCurr7 = timeline7.reduce((s, d) => s + d.reps, 0);
  const repsPrev7 = prev7.reduce((s, d) => s + d.reps, 0);
  const repsDeltaPct = repsPrev7 > 0 ? Math.round(((repsCurr7 - repsPrev7) / repsPrev7) * 100) : repsCurr7 > 0 ? 100 : 0;

  const burnCurr7 = timeline7.reduce((s, d) => s + d.burnedKcal, 0);
  const burnPrev7 = prev7.reduce((s, d) => s + d.burnedKcal, 0);
  const burnDeltaPct = burnPrev7 > 0 ? Math.round(((burnCurr7 - burnPrev7) / burnPrev7) * 100) : burnCurr7 > 0 ? 100 : 0;

  const accCurr = timeline7.filter((d) => d.accuracy > 0);
  const accPrev = prev7.filter((d) => d.accuracy > 0);
  const avgAccCurr = accCurr.length ? Math.round(accCurr.reduce((s, d) => s + d.accuracy, 0) / accCurr.length) : 0;
  const avgAccPrev = accPrev.length ? Math.round(accPrev.reduce((s, d) => s + d.accuracy, 0) / accPrev.length) : 0;
  const accuracyDeltaPts = avgAccPrev > 0 && avgAccCurr > 0 ? avgAccCurr - avgAccPrev : 0;

  const loggedNutri7 = timeline7.filter((d) => d.eatenKcal > 0);
  const nutritionLoggedDays7 = loggedNutri7.length;
  const avgEaten7 = nutritionLoggedDays7
    ? Math.round(loggedNutri7.reduce((s, d) => s + d.eatenKcal, 0) / nutritionLoggedDays7)
    : 0;
  const avgBurn7 = Math.round(burnCurr7 / 7);

  // 6 muscle group balance across last 30 days (or all records)
  const muscleMap = new Map<string, { sessions: number; reps: number; calories: number }>();
  for (const g of MUSCLE_GROUPS) muscleMap.set(g.key, { sessions: 0, reps: 0, calories: 0 });
  const cutoff30 = shiftDateKey(today, -30);
  const recent30 = allWorkouts.filter((w) => w.dateKey >= cutoff30);
  const pool = recent30.length > 0 ? recent30 : allWorkouts;

  for (const w of pool) {
    const cur = muscleMap.get(w.category) || { sessions: 0, reps: 0, calories: 0 };
    cur.sessions += 1;
    cur.reps += w.reps;
    cur.calories += Math.round(w.caloriesBurned);
    muscleMap.set(w.category, cur);
  }
  const totalMuscleSessions = Math.max(1, pool.length);
  const muscleBalance: MuscleBalanceItem[] = MUSCLE_GROUPS.map((g) => {
    const stat = muscleMap.get(g.key)!;
    return {
      key: g.key,
      label: g.label,
      sessions: stat.sessions,
      reps: stat.reps,
      calories: stat.calories,
      sharePct: pool.length > 0 ? Math.round((stat.sessions / totalMuscleSessions) * 100) : 0
    };
  });

  const sortedBySessions = [...muscleBalance].sort((a, b) => b.sessions - a.sessions);
  const strongestMuscle = sortedBySessions[0]?.sessions > 0 ? sortedBySessions[0] : null;
  const neglectedMuscles = muscleBalance.filter((m) => m.sessions === 0);

  const consistencyScore = Math.min(
    100,
    Math.round((activeDays14 / 10) * 55 + (avgAccuracy14 / 100) * 25 + (nutritionLoggedDays7 / 7) * 20)
  );

  let motivationHeadline = "Khởi động hành trình thay đổi vóc dáng của bạn";
  let motivationSub = "Hoàn thành buổi tập đầu tiên và ghi nhật ký bữa ăn để thấy biểu đồ tiến bộ chuyển mình mỗi ngày.";

  if (streakDays >= 5) {
    motivationHeadline = `Phong độ ấn tượng — Chuỗi ${streakDays} ngày tập liên tiếp!`;
    motivationSub = `14 ngày qua bạn đã hoàn thành ${totalReps14} reps hợp lệ, đốt ${totalBurn14} kcal với độ chuẩn form ${avgAccuracy14}%. Tiếp tục giữ đà này!`;
  } else if (activeDays14 >= 4) {
    motivationHeadline = `Đang tạo đà rất tốt — ${activeDays14}/14 ngày hoạt động đều đặn`;
    motivationSub =
      repsDeltaPct > 0
        ? `Khối lượng reps tuần này tăng +${repsDeltaPct}% so với tuần trước. Cơ thể bạn đang thích nghi tích cực!`
        : `Tổng ${totalReps14} reps hợp lệ và ${totalBurn14} kcal tiêu hao trong 2 tuần qua. Chỉ cần thêm 1–2 buổi để bứt phá chuỗi tập.`;
  } else if (activeDays14 > 0) {
    motivationHeadline = `Bước khởi đầu vững chắc — Đã tích lũy ${totalReps14} reps hợp lệ`;
    motivationSub = `Độ chuẩn kỹ thuật đạt ${avgAccuracy14}%. Duy trì 3–5 buổi/tuần kết hợp ăn đủ đạm sẽ giúp bạn thấy rõ thay đổi sau 2–4 tuần.`;
  }

  const goalKey = normalizeGoal(profile?.goal);
  let eatingTrainingInsight = "";
  if (nutritionLoggedDays7 === 0) {
    eatingTrainingInsight = `Chưa có dữ liệu bữa ăn trong 7 ngày qua. Ghi nhật ký dinh dưỡng hằng ngày để hệ thống đối chiếu lượng nạp vào với TDEE ${targetTdee} kcal và mức đốt tập luyện.`;
  } else {
    const avgNet = avgEaten7 - avgBurn7;
    const diff = avgNet - targetTdee;
    if (goalKey === "weightLoss") {
      eatingTrainingInsight =
        diff <= 0
          ? `7 ngày qua: nạp TB ${avgEaten7} kcal/ngày, tập đốt TB ${avgBurn7} kcal/ngày → năng lượng ròng thấp hơn TDEE ${Math.abs(diff)} kcal/ngày, rất thuận lợi cho tiến trình Giảm mỡ.`
          : `7 ngày qua: nạp TB ${avgEaten7} kcal/ngày, tập đốt TB ${avgBurn7} kcal/ngày → năng lượng ròng đang vượt TDEE +${diff} kcal/ngày. Siết nhẹ tinh bột tối sẽ thấy vòng eo thay đổi nhanh hơn.`;
    } else if (goalKey === "muscleGain") {
      eatingTrainingInsight =
        diff >= -100
          ? `7 ngày qua: nạp TB ${avgEaten7} kcal/ngày kết hợp tập đốt ${avgBurn7} kcal/ngày → mức nạp phù hợp để tái tạo và phát triển khối cơ.`
          : `7 ngày qua: nạp TB ${avgEaten7} kcal/ngày thấp hơn TDEE ${targetTdee} kcal → hãy tăng thêm khẩu phần đạm và bữa phụ để tăng cơ hiệu quả.`;
    } else {
      eatingTrainingInsight = `7 ngày qua: nạp TB ${avgEaten7} kcal/ngày, tập đốt TB ${avgBurn7} kcal/ngày (ròng ${avgNet} kcal vs TDEE ${targetTdee} kcal) giúp giữ vóc dáng và thể lực cân bằng.`;
    }
  }

  return {
    timeline14,
    timeline7,
    streakDays,
    activeDays14,
    totalBurn14,
    totalReps14,
    totalMinutes14,
    avgAccuracy14,
    repsDeltaPct,
    burnDeltaPct,
    accuracyDeltaPts,
    avgEaten7,
    avgBurn7,
    nutritionLoggedDays7,
    muscleBalance,
    strongestMuscle,
    neglectedMuscles,
    motivationHeadline,
    motivationSub,
    eatingTrainingInsight,
    consistencyScore
  };
}
