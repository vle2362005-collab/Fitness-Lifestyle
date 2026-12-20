"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import {
  Bar,
  CartesianGrid,
  ComposedChart,
  Line,
  ReferenceLine,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis
} from "recharts";
import {
  Activity,
  AlertTriangle,
  Calendar,
  Camera,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Dumbbell,
  Flame,
  RefreshCw,
  Sparkles,
  TrendingUp,
  Utensils
} from "lucide-react";
import { api, getStoredSession, toAssetUrl } from "@/services/api";
import { isTimeBasedExercise } from "@/lib/dacn";
import type { Exercise, MedicalProfile, NutritionLog, WorkoutAnalysis, WorkoutSession } from "@/lib/types";
import {
  buildOverallTransformation,
  evaluateDailyTrainingLoad,
  localDateKey,
  mergeActivityRecords,
  shiftDateKey,
  shortDateLabel
} from "@/lib/progressCoach";

type ViewMode = "daily" | "overview";

function accuracyStatus(value: number) {
  if (!value) return "Chưa chấm";
  if (value >= 85) return "Đạt chuẩn";
  if (value >= 70) return "Ổn định";
  return "Cần chỉnh form";
}

function formatSignedPct(val: number) {
  if (val > 0) return `+${val}%`;
  return `${val}%`;
}

export default function ProgressPage() {
  const [viewMode, setViewMode] = useState<ViewMode>("daily");
  const [selectedDate, setSelectedDate] = useState<string>(() => localDateKey());
  const [workouts, setWorkouts] = useState<WorkoutSession[]>([]);
  const [analyses, setAnalyses] = useState<WorkoutAnalysis[]>([]);
  const [exercises, setExercises] = useState<Exercise[]>([]);
  const [nutritionLogs, setNutritionLogs] = useState<NutritionLog[]>([]);
  const [profile, setProfile] = useState<MedicalProfile | null>(null);
  const [username, setUsername] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  async function load() {
    setError("");
    setLoading(true);
    try {
      const today = localDateKey();
      const from30 = shiftDateKey(today, -30);
      const [w, a, ex, p, nLogs] = await Promise.all([
        api.workout.list().catch(() => [] as WorkoutSession[]),
        api.analysis.list().catch(() => [] as WorkoutAnalysis[]),
        api.exercises.list().catch(() => [] as Exercise[]),
        api.profile.get().catch(() => null),
        api.nutrition.logs(from30, today).catch(() => [] as NutritionLog[])
      ]);
      setWorkouts(w);
      setAnalyses(a);
      setExercises(ex);
      setProfile(p);
      setNutritionLogs(nLogs);
    } catch (err: any) {
      setError(err?.message || "Không tải được dữ liệu tiến độ");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    const session = getStoredSession();
    if (session?.username) setUsername(session.username);
    load();
  }, []);

  const allActivities = useMemo(
    () => mergeActivityRecords(workouts, analyses, exercises),
    [workouts, analyses, exercises]
  );

  const selectedDayWorkouts = useMemo(
    () => allActivities.filter((item) => item.dateKey === selectedDate),
    [allActivities, selectedDate]
  );

  const selectedDayNutrition = useMemo(
    () => nutritionLogs.filter((n) => localDateKey(n.date || n.logDate) === selectedDate),
    [nutritionLogs, selectedDate]
  );

  const dailyEval = useMemo(
    () =>
      evaluateDailyTrainingLoad({
        dateKey: selectedDate,
        profile,
        dayWorkouts: selectedDayWorkouts,
        dayNutrition: selectedDayNutrition
      }),
    [selectedDate, profile, selectedDayWorkouts, selectedDayNutrition]
  );

  const overview = useMemo(
    () =>
      buildOverallTransformation({
        allWorkouts: allActivities,
        nutritionLogs,
        profile
      }),
    [allActivities, nutritionLogs, profile]
  );

  const avatarSrc = useMemo(() => toAssetUrl(profile?.avatarUrl), [profile?.avatarUrl]);
  const todayStr = localDateKey();

  // Radial gauge SVG constants (270° arc)
  const radius = 56;
  const circumference = 2 * Math.PI * radius;
  const arcLength = circumference * 0.75;
  const clampedLoad = Math.max(0, Math.min(1, dailyEval.loadRatio));
  const dashOffset = arcLength * (1 - clampedLoad);
  const overloadArcRatio = dailyEval.status === "overload" ? Math.min(1, Math.max(0.25, dailyEval.overloadRatio - 0.65)) : 0;

  const gaugeColor =
    dailyEval.isRedAlert
      ? "#e5484d"
      : dailyEval.status === "optimal"
        ? "#4cc38a"
        : dailyEval.status === "under"
          ? "#d99b26"
          : "#3b82f6";

  const alertBannerClass = dailyEval.isRedAlert
    ? "red-alert"
    : dailyEval.status === "optimal"
      ? "balanced"
      : "amber";

  const energyScaleMax = Math.max(dailyEval.tdee, dailyEval.eatenKcal, dailyEval.burnedKcal * 4, 1500);

  return (
    <section className="page stack" style={{ gap: 24 }}>
      <div className="between" style={{ alignItems: "flex-end" }}>
        <div>
          <p className="page-eyebrow">Phân tích cá nhân hóa theo BMI · TDEE · Mục tiêu</p>
          <h1 className="page-title">Tiến độ &amp; Chuyển hóa</h1>
          <p className="page-subtitle">
            Tách biệt theo dõi khối lượng tập từng ngày với toàn cảnh tiến bộ tập luyện và ăn uống
          </p>
        </div>

        <div className="row" style={{ gap: 10 }}>
          <div className="progress-mode-switch" role="tablist" aria-label="Chế độ xem tiến độ">
            <button
              type="button"
              role="tab"
              aria-selected={viewMode === "daily"}
              className={`progress-mode-btn ${viewMode === "daily" ? "active" : ""}`}
              onClick={() => setViewMode("daily")}
            >
              <Calendar size={15} strokeWidth={1.7} /> Theo ngày
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={viewMode === "overview"}
              className={`progress-mode-btn ${viewMode === "overview" ? "active" : ""}`}
              onClick={() => setViewMode("overview")}
            >
              <TrendingUp size={15} strokeWidth={1.7} /> Tổng quan
            </button>
          </div>
          <button className="btn secondary" type="button" onClick={load} disabled={loading}>
            <RefreshCw size={15} strokeWidth={1.6} /> Làm mới
          </button>
        </div>
      </div>

      {error && <div className="notice error">{error}</div>}

      {!dailyEval.hasProfile && (
        <div className="notice warn between" style={{ gap: 12 }}>
          <span>
            Bạn chưa nhập đầy đủ hồ sơ sức khỏe — hệ thống đang tạm dùng mốc mặc định (BMI 21.5 · TDEE 2000 kcal). Hãy cập nhật chiều cao, cân nặng và mục tiêu để cảnh báo tập thừa/thiếu chính xác nhất.
          </span>
          <Link href="/profile" className="btn secondary" style={{ flexShrink: 0 }}>
            Cập nhật hồ sơ
          </Link>
        </div>
      )}

      {/* ==================== CHẾ ĐỘ 1: TIẾN ĐỘ THEO NGÀY ==================== */}
      {viewMode === "daily" && (
        <div className="stack" style={{ gap: 20 }}>
          {/* Thanh chọn ngày + badge hồ sơ */}
          <div className="card progress-date-bar">
            <div className="row" style={{ gap: 8 }}>
              <button
                type="button"
                className="btn secondary"
                aria-label="Ngày trước"
                onClick={() => setSelectedDate(shiftDateKey(selectedDate, -1))}
                style={{ padding: "0 10px" }}
              >
                <ChevronLeft size={16} />
              </button>
              <input
                type="date"
                className="input mono"
                value={selectedDate}
                max={todayStr}
                onChange={(e) => e.target.value && setSelectedDate(e.target.value)}
                style={{ width: 168 }}
              />
              <button
                type="button"
                className="btn secondary"
                aria-label="Ngày sau"
                disabled={selectedDate >= todayStr}
                onClick={() => setSelectedDate(shiftDateKey(selectedDate, 1))}
                style={{ padding: "0 10px" }}
              >
                <ChevronRight size={16} />
              </button>
              {selectedDate !== todayStr && (
                <button
                  type="button"
                  className="btn secondary"
                  onClick={() => setSelectedDate(todayStr)}
                >
                  Hôm nay
                </button>
              )}
            </div>

            <div className="row" style={{ gap: 8 }}>
              <span className="pill">
                BMI <strong className="mono">{dailyEval.bmi.toFixed(1)}</strong> · {dailyEval.bmiLabel}
              </span>
              <span className="pill">
                TDEE <strong className="mono">{dailyEval.tdee}</strong> kcal
              </span>
              <span className="pill" style={{ borderColor: "var(--brand-line)", color: "#93c5fd" }}>
                Mục tiêu: {dailyEval.goalLabel}
              </span>
            </div>
          </div>

          {/* Đồ họa động đánh giá khối lượng tập 1 ngày + cảnh báo đỏ */}
          <div className="card stack" style={{ gap: 16 }}>
            <div className={`nutrition-alert-banner ${alertBannerClass}`}>
              <div className="row" style={{ gap: 12, alignItems: "flex-start" }}>
                {dailyEval.isRedAlert ? (
                  <AlertTriangle size={20} strokeWidth={1.9} style={{ color: "#ff7b80", flexShrink: 0, marginTop: 2 }} />
                ) : dailyEval.status === "optimal" ? (
                  <CheckCircle2 size={20} strokeWidth={1.7} style={{ color: "#4cc38a", flexShrink: 0, marginTop: 2 }} />
                ) : (
                  <Activity size={20} strokeWidth={1.7} style={{ color: gaugeColor, flexShrink: 0, marginTop: 2 }} />
                )}
                <div style={{ flex: 1, minWidth: 220 }}>
                  <strong style={{ color: dailyEval.isRedAlert ? "#ffb4b6" : "var(--text-strong)", fontSize: 15 }}>
                    {dailyEval.headline}
                  </strong>
                  <p className="metric-note" style={{ color: "var(--text)", marginTop: 4 }}>
                    {dailyEval.detail}
                  </p>
                  <p className="metric-note" style={{ color: dailyEval.isRedAlert ? "#fca5a5" : "#93c5fd", marginTop: 4 }}>
                    Khuyến nghị: {dailyEval.recommendation}
                  </p>
                </div>
              </div>

              <span
                className="mono"
                style={{
                  padding: "6px 12px",
                  borderRadius: 6,
                  fontWeight: 600,
                  fontSize: 13,
                  background: "rgba(6, 10, 20, 0.72)",
                  border: `1px solid ${gaugeColor}66`,
                  color: gaugeColor,
                  flexShrink: 0
                }}
              >
                {dailyEval.badgeText}
              </span>
            </div>

            <div className="calorie-gauge-card">
              <div className="progress-gauge-wrap">
                <svg width="156" height="156" viewBox="0 0 156 156" aria-label="Đồng hồ khối lượng tập luyện trong ngày">
                  {/* Track nền 270° */}
                  <circle
                    cx="78"
                    cy="78"
                    r={radius}
                    fill="none"
                    stroke="rgba(147, 197, 253, 0.12)"
                    strokeWidth="12"
                    strokeDasharray={`${arcLength} ${circumference}`}
                    strokeLinecap="round"
                    transform="rotate(135 78 78)"
                  />
                  {/* Vòng tiến độ động */}
                  <circle
                    className="calorie-gauge-arc"
                    cx="78"
                    cy="78"
                    r={radius}
                    fill="none"
                    stroke={gaugeColor}
                    strokeWidth="12"
                    strokeDasharray={`${arcLength} ${circumference}`}
                    strokeDashoffset={dashOffset}
                    strokeLinecap="round"
                    transform="rotate(135 78 78)"
                  />
                  {/* Vòng ngoài cảnh báo đỏ khi tập quá tải */}
                  {overloadArcRatio > 0 && (
                    <circle
                      className="overload-ring-pulse"
                      cx="78"
                      cy="78"
                      r={radius + 11}
                      fill="none"
                      stroke="#e5484d"
                      strokeWidth="3.5"
                      strokeDasharray={`${arcLength * overloadArcRatio} ${circumference}`}
                      strokeLinecap="round"
                      transform="rotate(135 78 78)"
                    />
                  )}
                  <text
                    x="78"
                    y="72"
                    textAnchor="middle"
                    fill={gaugeColor}
                    fontSize="24"
                    fontWeight="600"
                    fontFamily="var(--font-telemetry)"
                  >
                    {dailyEval.percentOfTarget}%
                  </text>
                  <text x="78" y="92" textAnchor="middle" fill="var(--muted)" fontSize="11.5">
                    {dailyEval.status === "overload"
                      ? "Vượt trần ngày"
                      : dailyEval.status === "optimal"
                        ? "Đủ chuẩn"
                        : dailyEval.status === "empty"
                          ? "Chưa vận động"
                          : "Đang hoàn thiện"}
                  </text>
                  <text x="78" y="114" textAnchor="middle" fill="var(--text)" fontSize="10.5" fontFamily="var(--font-telemetry)">
                    {dailyEval.burnedKcal}/{dailyEval.targetBurnKcal} kcal
                  </text>
                </svg>
              </div>

              <div className="grid" style={{ width: "100%" }}>
                <div className="card soft col-3 kpi" style={{ minHeight: 102, padding: 14 }}>
                  <span className="kpi-label">Đốt ngày {shortDateLabel(selectedDate)}</span>
                  <strong style={{ fontSize: 22, color: gaugeColor }}>{dailyEval.burnedKcal} kcal</strong>
                  <p className="metric-note">
                    {dailyEval.excessBurnKcal > 0
                      ? `Vượt trần +${dailyEval.excessBurnKcal} kcal`
                      : dailyEval.missingBurnKcal > 0
                        ? `Còn thiếu ${dailyEval.missingBurnKcal} kcal`
                        : "Đạt mục tiêu tiêu hao"}
                  </p>
                </div>
                <div className="card soft col-3 kpi" style={{ minHeight: 102, padding: 14 }}>
                  <span className="kpi-label">Thời lượng / Reps</span>
                  <strong style={{ fontSize: 22 }}>
                    {Math.round(dailyEval.durationMinutes)}p · {dailyEval.reps}
                  </strong>
                  <p className="metric-note">
                    Gợi ý: {dailyEval.targetMinutes}p · {dailyEval.targetReps} reps
                  </p>
                </div>
                <div className="card soft col-3 kpi" style={{ minHeight: 102, padding: 14 }}>
                  <span className="kpi-label">Ngưỡng an toàn ngày</span>
                  <strong style={{ fontSize: 22 }}>&le; {dailyEval.maxSafeBurnKcal} kcal</strong>
                  <p className="metric-note">
                    Tối đa {dailyEval.maxSafeMinutes} phút ({dailyEval.goalLabel})
                  </p>
                </div>
                <div className="card soft col-3 kpi" style={{ minHeight: 102, padding: 14 }}>
                  <span className="kpi-label">Chuẩn form trong ngày</span>
                  <strong style={{ fontSize: 22, color: dailyEval.avgAccuracy >= 85 ? "var(--success)" : "var(--text-strong)" }}>
                    {dailyEval.avgAccuracy > 0 ? `${dailyEval.avgAccuracy}%` : "—"}
                  </strong>
                  <p className="metric-note">{dailyEval.sessionsCount} phiên tập đã lưu</p>
                </div>
              </div>
            </div>
          </div>

          {/* Cân bằng Tập luyện ↔ Ăn uống trong ngày */}
          <div className="card stack" style={{ gap: 14 }}>
            <div className="between">
              <div>
                <h2 className="card-title" style={{ marginBottom: 4 }}>
                  Cân bằng Nạp vào (Ăn uống) &amp; Tiêu hao (Tập luyện)
                </h2>
                <p className="metric-note">
                  Đối chiếu năng lượng ngày {shortDateLabel(selectedDate)} với mốc TDEE {dailyEval.tdee} kcal
                </p>
              </div>
              <div className="row" style={{ gap: 8 }}>
                <Link href="/nutrition" className="btn secondary">
                  <Utensils size={14} /> Nhật ký ăn
                </Link>
                <Link href="/ai-coach" className="btn">
                  <Dumbbell size={14} /> Tập với AI Coach
                </Link>
              </div>
            </div>

            <div className="energy-compare-grid">
              <div className="energy-bar-row">
                <div className="between small">
                  <span>Nạp vào từ ăn uống</span>
                  <strong className="mono" style={{ color: "#4cc38a" }}>
                    {dailyEval.eatenKcal} kcal · {dailyEval.eatenProtein}g đạm
                  </strong>
                </div>
                <div className="progress-bar" style={{ height: 10 }}>
                  <span
                    style={{
                      ["--value" as any]: `${Math.min(100, Math.round((dailyEval.eatenKcal / energyScaleMax) * 100))}%`,
                      background: "linear-gradient(90deg, #3b82f6, #4cc38a)"
                    }}
                  />
                </div>
              </div>

              <div className="energy-bar-row">
                <div className="between small">
                  <span>Tiêu hao qua tập luyện (mục tiêu {dailyEval.targetBurnKcal} kcal)</span>
                  <strong className="mono" style={{ color: gaugeColor }}>
                    {dailyEval.burnedKcal} kcal
                  </strong>
                </div>
                <div className="progress-bar" style={{ height: 10 }}>
                  <span
                    style={{
                      ["--value" as any]: `${Math.min(100, Math.round((dailyEval.burnedKcal / Math.max(1, dailyEval.maxSafeBurnKcal)) * 100))}%`,
                      background: gaugeColor
                    }}
                  />
                </div>
              </div>

              <div className="energy-bar-row">
                <div className="between small">
                  <span>Năng lượng ròng (Nạp − Đốt) so với TDEE {dailyEval.tdee} kcal</span>
                  <strong className="mono" style={{ color: "var(--text-strong)" }}>
                    {dailyEval.eatenKcal > 0 ? `${dailyEval.netKcal} kcal` : "Chưa ghi bữa ăn"}
                  </strong>
                </div>
                <div className="progress-bar" style={{ height: 10 }}>
                  <span
                    style={{
                      ["--value" as any]: `${dailyEval.eatenKcal > 0 ? Math.min(100, Math.max(4, Math.round((Math.max(0, dailyEval.netKcal) / energyScaleMax) * 100))) : 0}%`,
                      background: "#93c5fd"
                    }}
                  />
                </div>
              </div>
            </div>

            <div className="health-formula">
              <p className="metric-note" style={{ color: "var(--text)" }}>
                {dailyEval.energyBalanceNote}
              </p>
            </div>
          </div>

          {/* Danh sách phiên tập của ngày đang chọn */}
          <div className="card stack">
            <div className="between">
              <h2 className="card-title" style={{ margin: 0 }}>
                Chi tiết bài tập ngày {shortDateLabel(selectedDate)}
              </h2>
              <span className="mono small muted">{selectedDayWorkouts.length} phiên tập</span>
            </div>

            {selectedDayWorkouts.length > 0 ? (
              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th>Bài tập</th>
                      <th>Thời lượng</th>
                      <th>Reps / Hiệp</th>
                      <th>Calories</th>
                      <th>Form</th>
                      <th>Giờ tập</th>
                    </tr>
                  </thead>
                  <tbody>
                    {selectedDayWorkouts.map((w) => {
                      const score = Math.round(w.accuracyScore);
                      return (
                        <tr key={w.id}>
                          <td style={{ color: "var(--text-strong)", fontWeight: 500 }}>{w.exerciseName}</td>
                          <td className="mono">{w.durationInSeconds > 0 ? `${Math.round(w.durationInSeconds)}s` : `${Math.round(w.durationMinutes)} phút`}</td>
                          <td className="mono">
                            {isTimeBasedExercise(w.exerciseName) ? "Giữ thời gian" : `${w.reps} / ${w.sets}`}
                          </td>
                          <td className="mono">{Number(w.caloriesBurned).toFixed(1)} kcal</td>
                          <td>
                            <span className="row" style={{ gap: 6 }}>
                              <span className={`status-dot ${score >= 85 ? "ok" : score >= 70 ? "active" : "warn"}`} />
                              <span className="mono">{score}%</span>
                              <span className="muted">· {accuracyStatus(score)}</span>
                            </span>
                          </td>
                          <td className="mono muted">
                            {new Date(w.timestamp).toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" })}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            ) : (
              <div className="between" style={{ padding: "12px 0" }}>
                <p className="muted small" style={{ margin: 0 }}>
                  Chưa có buổi tập nào được ghi nhận trong ngày {shortDateLabel(selectedDate)}.
                </p>
                <Link href="/ai-coach" className="btn secondary">
                  Bắt đầu 1 phiên tập ngay
                </Link>
              </div>
            )}
          </div>
        </div>
      )}

      {/* ==================== CHẾ ĐỘ 2: TIẾN ĐỘ TỔNG QUAN ==================== */}
      {viewMode === "overview" && (
        <div className="stack" style={{ gap: 20 }}>
          {/* Hero động lực + ảnh bản thân từ Hồ sơ sức khỏe + Streak */}
          <div className="card transformation-hero">
            <div className="transformation-hero-left">
              <div className="transformation-avatar">
                {avatarSrc ? (
                  <img src={avatarSrc} alt={username || "Ảnh hồ sơ"} />
                ) : (
                  <div className="profile-avatar-placeholder">
                    <span>{(username || "FL").slice(0, 2).toUpperCase()}</span>
                  </div>
                )}
              </div>

              <div className="stack" style={{ gap: 6 }}>
                <div className="row" style={{ gap: 8 }}>
                  <span className="streak-chip">
                    <Flame size={14} strokeWidth={2} /> Chuỗi {overview.streakDays} ngày liên tiếp
                  </span>
                  <span className="pill">
                    <Sparkles size={13} /> Điểm đều đặn <strong className="mono">{overview.consistencyScore}/100</strong>
                  </span>
                  <Link href="/profile" className="pill" style={{ borderColor: "var(--brand-line)", color: "#93c5fd" }}>
                    <Camera size={13} /> {avatarSrc ? "Đổi ảnh hồ sơ" : "Thêm ảnh bản thân"}
                  </Link>
                </div>

                <h2 className="card-title" style={{ margin: 0, fontSize: 20 }}>
                  {overview.motivationHeadline}
                </h2>
                <p className="metric-note" style={{ color: "var(--text)", fontSize: 13.5 }}>
                  {overview.motivationSub}
                </p>

                <div className="row" style={{ gap: 8, marginTop: 4 }}>
                  <span className="pill">BMI <strong className="mono">{dailyEval.bmi.toFixed(1)}</strong> ({dailyEval.bmiLabel})</span>
                  <span className="pill">TDEE <strong className="mono">{dailyEval.tdee}</strong> kcal</span>
                  <span className="pill">Mục tiêu: {dailyEval.goalLabel}</span>
                </div>
              </div>
            </div>

            <div className="transformation-deltas">
              <div className="delta-tile">
                <span className="kpi-label">Reps tuần này</span>
                <strong className="mono" style={{ color: overview.repsDeltaPct >= 0 ? "var(--success)" : "#d99b26" }}>
                  {formatSignedPct(overview.repsDeltaPct)}
                </strong>
                <span className="metric-note">so với 7 ngày trước</span>
              </div>
              <div className="delta-tile">
                <span className="kpi-label">Tiêu hao tuần này</span>
                <strong className="mono" style={{ color: overview.burnDeltaPct >= 0 ? "var(--success)" : "#d99b26" }}>
                  {formatSignedPct(overview.burnDeltaPct)}
                </strong>
                <span className="metric-note">năng lượng vận động</span>
              </div>
              <div className="delta-tile">
                <span className="kpi-label">Độ chuẩn form</span>
                <strong className="mono" style={{ color: overview.accuracyDeltaPts >= 0 ? "var(--success)" : "#d99b26" }}>
                  {overview.accuracyDeltaPts > 0 ? `+${overview.accuracyDeltaPts}%` : `${overview.accuracyDeltaPts}%`}
                </strong>
                <span className="metric-note">biến thiên 7 ngày</span>
              </div>
            </div>
          </div>

          {/* 4 KPI Tổng quan 14 ngày */}
          <div className="grid">
            <div className="card col-3 kpi">
              <span className="kpi-label">Calories đốt (14 ngày)</span>
              <strong>{overview.totalBurn14} kcal</strong>
              <p className="metric-note">
                TB {overview.activeDays14 ? Math.round(overview.totalBurn14 / overview.activeDays14) : 0} kcal / ngày tập
              </p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Tổng reps hợp lệ</span>
              <strong>{overview.totalReps14}</strong>
              <p className="metric-note">
                {Math.floor(overview.totalReps14 / 12)} hiệp · {overview.totalMinutes14} phút tập
              </p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Điểm form trung bình</span>
              <strong style={{ color: overview.avgAccuracy14 >= 85 ? "var(--success)" : "var(--text-strong)" }}>
                {overview.avgAccuracy14}%
              </strong>
              <p className="metric-note">{accuracyStatus(overview.avgAccuracy14)}</p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Tần suất 14 ngày</span>
              <strong>{overview.activeDays14} / 14 ngày</strong>
              <p className="metric-note">Đã ghi ăn uống {overview.nutritionLoggedDays7}/7 ngày gần nhất</p>
            </div>
          </div>

          {/* Biểu đồ chính (col-8): 14 ngày Tiêu hao & Độ ổn định tư thế + (col-4) Cân bằng 6 nhóm cơ */}
          <div className="grid">
            <div className="card col-8 stack">
              <div className="between">
                <div>
                  <h2 className="card-title" style={{ marginBottom: 4 }}>
                    Biến chuyển 14 ngày: Tiêu hao (kcal) &amp; Độ chuẩn form (%)
                  </h2>
                  <p className="metric-note">
                    Cột xanh dương thể hiện năng lượng tập đốt mỗi ngày; đường xanh ngọc theo dõi độ ổn định tư thế AI Coach
                  </p>
                </div>
                <span className="mono small muted">Mốc chuẩn 85%</span>
              </div>
              <div style={{ height: 300 }}>
                <ResponsiveContainer width="100%" height="100%">
                  <ComposedChart data={overview.timeline14} margin={{ top: 12, right: 8, left: -16, bottom: 4 }}>
                    <CartesianGrid stroke="rgba(147, 197, 253, 0.08)" vertical={false} />
                    <XAxis
                      dataKey="label"
                      axisLine={{ stroke: "rgba(147, 197, 253, 0.12)" }}
                      tickLine={false}
                      tick={{ fill: "#8b98b8", fontSize: 11.5, fontFamily: "var(--font-telemetry)" }}
                    />
                    <YAxis
                      yAxisId="left"
                      axisLine={false}
                      tickLine={false}
                      tick={{ fill: "#8b98b8", fontSize: 11.5, fontFamily: "var(--font-telemetry)" }}
                    />
                    <YAxis
                      yAxisId="right"
                      orientation="right"
                      domain={[0, 100]}
                      axisLine={false}
                      tickLine={false}
                      tick={{ fill: "#4cc38a", fontSize: 11.5, fontFamily: "var(--font-telemetry)" }}
                    />
                    <Tooltip
                      formatter={(value: any, name: any) =>
                        name === "accuracy" ? [`${value}%`, "Độ chuẩn form"] : [`${value} kcal`, "Tiêu hao tập"]
                      }
                      labelFormatter={(_, payload) => payload?.[0]?.payload?.date || ""}
                    />
                    <Bar yAxisId="left" dataKey="burnedKcal" fill="#3b82f6" radius={[4, 4, 0, 0]} barSize={18} />
                    <Line
                      yAxisId="right"
                      type="monotone"
                      dataKey="accuracy"
                      stroke="#4cc38a"
                      strokeWidth={2.4}
                      dot={{ r: 3, fill: "#4cc38a" }}
                    />
                  </ComposedChart>
                </ResponsiveContainer>
              </div>
              <div className="chart-helper">
                <span className="row" style={{ gap: 6 }}>
                  <span className="status-dot active" /> Cột: Calories đốt mỗi ngày
                </span>
                <span className="row" style={{ gap: 6 }}>
                  <span className="status-dot ok" /> Đường: Độ chuẩn tư thế (%)
                </span>
              </div>
            </div>

            <div className="card col-4 stack">
              <div>
                <h2 className="card-title" style={{ marginBottom: 4 }}>Cân bằng 6 nhóm cơ</h2>
                <p className="metric-note">Phân bổ tỷ trọng các buổi tập trong 30 ngày gần nhất</p>
              </div>

              <div className="ranked-bar-list">
                {overview.muscleBalance.map((m) => (
                  <div className="ranked-bar-item" key={m.key}>
                    <div className="ranked-bar-head">
                      <span style={{ color: m.sessions > 0 ? "var(--text-strong)" : "var(--muted)" }}>
                        {m.label}
                      </span>
                      <span className="mono" style={{ color: m.sessions > 0 ? "#93c5fd" : "var(--muted)" }}>
                        {m.sessions} buổi · {m.sharePct}%
                      </span>
                    </div>
                    <div className="progress-bar" style={{ height: 7 }}>
                      <span
                        style={{
                          ["--value" as any]: `${m.sessions > 0 ? Math.max(8, m.sharePct) : 0}%`,
                          background:
                            overview.strongestMuscle?.key === m.key
                              ? "linear-gradient(90deg, #3b82f6, #4cc38a)"
                              : "rgba(96, 165, 250, 0.55)"
                        }}
                      />
                    </div>
                  </div>
                ))}
              </div>

              <div className="health-formula" style={{ marginTop: "auto" }}>
                <p className="metric-note" style={{ color: "var(--text)" }}>
                  {overview.neglectedMuscles.length > 0 && overview.neglectedMuscles.length < 6
                    ? `Gợi ý cân bằng vóc dáng: Bạn chưa tập nhóm ${overview.neglectedMuscles
                        .slice(0, 2)
                        .map((x) => x.label)
                        .join(", ")} gần đây.`
                    : overview.strongestMuscle
                      ? `Nhóm cơ nổi bật nhất: ${overview.strongestMuscle.label} (${overview.strongestMuscle.reps} reps). Tiếp tục phân bổ đều các buổi!`
                      : "Hoàn thành các bài tập khác nhau để biểu đồ cân bằng 6 nhóm cơ sáng lên!"}
                </p>
              </div>
            </div>
          </div>

          {/* Biểu đồ 7 ngày: Ăn uống vs Tập luyện vs Mục tiêu TDEE */}
          <div className="card stack">
            <div className="between">
              <div>
                <h2 className="card-title" style={{ marginBottom: 4 }}>
                  Bức tranh 7 ngày: Ăn uống (Nạp vào) &amp; Tập luyện (Tiêu hao) vs TDEE
                </h2>
                <p className="metric-note">
                  Kết hợp ăn đúng khẩu phần và tập đều đặn giúp bạn nhìn thấy sự thay đổi thực tế của cơ thể
                </p>
              </div>
              <span className="pill">
                Đường chuẩn TDEE: <strong className="mono">{dailyEval.tdee} kcal</strong>
              </span>
            </div>

            <div style={{ height: 280 }}>
              <ResponsiveContainer width="100%" height="100%">
                <ComposedChart data={overview.timeline7} margin={{ top: 14, right: 12, left: -12, bottom: 4 }}>
                  <CartesianGrid stroke="rgba(147, 197, 253, 0.08)" vertical={false} />
                  <XAxis
                    dataKey="label"
                    axisLine={{ stroke: "rgba(147, 197, 253, 0.12)" }}
                    tickLine={false}
                    tick={{ fill: "#8b98b8", fontSize: 12, fontFamily: "var(--font-telemetry)" }}
                  />
                  <YAxis
                    axisLine={false}
                    tickLine={false}
                    tick={{ fill: "#8b98b8", fontSize: 12, fontFamily: "var(--font-telemetry)" }}
                  />
                  <Tooltip
                    formatter={(value: any, name: any) => {
                      if (name === "eatenKcal") return [`${value} kcal`, "Ăn vào"];
                      if (name === "burnedKcal") return [`${value} kcal`, "Tập đốt"];
                      return [`${value} kcal`, name];
                    }}
                    labelFormatter={(_, payload) => payload?.[0]?.payload?.date || ""}
                  />
                  <ReferenceLine
                    y={dailyEval.tdee}
                    stroke="#d99b26"
                    strokeDasharray="5 5"
                    strokeWidth={1.6}
                  />
                  <Bar dataKey="eatenKcal" fill="#3b82f6" radius={[4, 4, 0, 0]} barSize={22} />
                  <Bar dataKey="burnedKcal" fill="#4cc38a" radius={[4, 4, 0, 0]} barSize={22} />
                </ComposedChart>
              </ResponsiveContainer>
            </div>

            <div className="between" style={{ gap: 12 }}>
              <div className="chart-helper">
                <span className="row" style={{ gap: 6 }}>
                  <span className="status-dot active" /> Nạp từ ăn uống (kcal)
                </span>
                <span className="row" style={{ gap: 6 }}>
                  <span className="status-dot ok" /> Đốt từ tập luyện (kcal)
                </span>
                <span className="row" style={{ gap: 6 }}>
                  <span className="status-dot warn" /> Mục tiêu TDEE ({dailyEval.tdee} kcal)
                </span>
              </div>
              <span className="mono small muted">
                TB 7 ngày: Ăn {overview.avgEaten7} kcal · Đốt {overview.avgBurn7} kcal
              </span>
            </div>

            <div className="health-formula">
              <p className="metric-note" style={{ color: "var(--text)" }}>
                {overview.eatingTrainingInsight}
              </p>
            </div>
          </div>

          {/* Lịch sử tổng hợp */}
          <div className="card stack">
            <div className="between">
              <h2 className="card-title" style={{ margin: 0 }}>Lịch sử tập gần nhất</h2>
              <span className="mono small muted">1 hiệp = 12 reps hợp lệ</span>
            </div>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>Bài tập</th>
                    <th>Thời lượng</th>
                    <th>Reps / Hiệp</th>
                    <th>Calories</th>
                    <th>Đánh giá tư thế</th>
                    <th>Thời điểm</th>
                  </tr>
                </thead>
                <tbody>
                  {allActivities.slice(0, 14).map((w) => {
                    const score = Math.round(Number(w.accuracyScore || 0));
                    return (
                      <tr key={w.id}>
                        <td style={{ color: "var(--text-strong)", fontWeight: 500 }}>{w.exerciseName}</td>
                        <td className="mono">{w.durationInSeconds > 0 ? `${Math.round(w.durationInSeconds)}s` : `${Math.round(w.durationMinutes)} phút`}</td>
                        <td className="mono">
                          {isTimeBasedExercise(w.exerciseName) ? "Giữ thời gian" : `${w.reps} / ${w.sets}`}
                        </td>
                        <td className="mono">{Number(w.caloriesBurned || 0).toFixed(1)} kcal</td>
                        <td>
                          <span className="row" style={{ gap: 6 }}>
                            <span className={`status-dot ${score >= 85 ? "ok" : score >= 70 ? "active" : "warn"}`} />
                            <span className="mono">{score}%</span>
                            <span className="muted">· {accuracyStatus(score)}</span>
                          </span>
                        </td>
                        <td className="mono muted">{new Date(w.timestamp).toLocaleString("vi-VN")}</td>
                      </tr>
                    );
                  })}
                  {!allActivities.length && (
                    <tr>
                      <td colSpan={6} className="muted">Chưa có buổi tập nào được lưu</td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}
    </section>
  );
}
