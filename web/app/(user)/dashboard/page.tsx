"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import { ArrowRight, RefreshCw } from "lucide-react";
import { api } from "@/services/api";
import { isTimeBasedExercise } from "@/lib/dacn";
import type { WorkoutAnalysis, WorkoutSession } from "@/lib/types";

type DailyWorkoutEntry = {
  key: string;
  source: "analysis" | "workout";
  exerciseName: string;
  date: string;
  durationSeconds: number;
  reps: number;
  sets: number;
  calories: number;
  accuracy: number;
  feedback?: string | null;
};

function toDateInputValue(date = new Date()) {
  const local = new Date(date.getTime() - date.getTimezoneOffset() * 60000);
  return local.toISOString().slice(0, 10);
}

function entryDate(value?: string | null) {
  if (!value) return toDateInputValue();
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return toDateInputValue();
  return toDateInputValue(date);
}

function normalizeAnalysis(item: WorkoutAnalysis): DailyWorkoutEntry {
  const reps = Math.max(0, Number(item.totalReps || 0));
  return {
    key: `analysis-${item.id}`,
    source: "analysis",
    exerciseName: item.exerciseName || `Bài tập #${item.exerciseId}`,
    date: entryDate(item.createdAt),
    durationSeconds: Math.max(0, Number(item.durationInSeconds || 0)),
    reps,
    sets: Math.max(0, Number(item.totalSets || 0)),
    calories: Math.max(0, Number(item.caloriesBurned || 0)),
    accuracy: Math.max(0, Number(item.accuracyScore || 0)),
    feedback: item.feedbackSummary
  };
}

function normalizeWorkout(item: WorkoutSession): DailyWorkoutEntry {
  const reps = Math.max(0, Number(item.reps || 0));
  const durationSeconds = Math.max(0, Number(item.durationInSeconds || 0) || Number(item.durationMinutes || 0) * 60);
  return {
    key: `workout-${item.id}`,
    source: "workout",
    exerciseName: item.exerciseName || `Bài tập #${item.exerciseId}`,
    date: entryDate(item.performedAt || item.date),
    durationSeconds,
    reps,
    sets: Math.max(0, Number(item.sets || 0)),
    calories: Math.max(0, Number(item.caloriesBurned || 0)),
    accuracy: Math.max(0, Number(item.accuracyScore || 0)),
    feedback: "Ghi nhận thủ công"
  };
}

function accuracyDeltaNote(value: number) {
  if (!value) return "Chưa có phiên chấm AI trong ngày";
  const diff = Math.round(value - 85);
  if (diff >= 0) return `+${diff}% so với mốc chuẩn 85%`;
  return `${diff}% so với mốc chuẩn 85%`;
}

function formatDuration(seconds: number) {
  const m = Math.floor(seconds / 60);
  const s = String(Math.round(seconds % 60)).padStart(2, "0");
  return `${m}:${s}`;
}

export default function DashboardPage() {
  const [entries, setEntries] = useState<DailyWorkoutEntry[]>([]);
  const [selectedDate, setSelectedDate] = useState(toDateInputValue());
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  async function load() {
    setLoading(true);
    setError("");
    try {
      const [analyses, workouts] = await Promise.all([
        api.analysis.list().catch(() => [] as WorkoutAnalysis[]),
        api.workout.list().catch(() => [] as WorkoutSession[])
      ]);

      const analysisWorkoutIds = new Set(
        analyses
          .map((item) => item.workoutSessionId)
          .filter((id): id is number => typeof id === "number" && id > 0)
      );

      const analysisEntries = analyses.map(normalizeAnalysis);
      const standaloneWorkoutEntries = workouts
        .filter((item) => !analysisWorkoutIds.has(item.id))
        .map(normalizeWorkout);

      setEntries([...analysisEntries, ...standaloneWorkoutEntries].filter((item) => item.durationSeconds > 0 || item.reps > 0));
    } catch (err: any) {
      setError(err?.message || "Không tải được dữ liệu tổng quan");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  const dailyEntries = useMemo(
    () => entries.filter((item) => item.date === selectedDate).sort((a, b) => b.key.localeCompare(a.key)),
    [entries, selectedDate]
  );

  const summary = useMemo(() => {
    const totalReps = dailyEntries.reduce((sum, item) => sum + item.reps, 0);
    const totalDurationSeconds = Math.round(dailyEntries.reduce((sum, item) => sum + item.durationSeconds, 0));
    const accuracyItems = dailyEntries.filter((item) => item.accuracy > 0);
    return {
      totalWorkouts: dailyEntries.length,
      caloriesBurned: Math.round(dailyEntries.reduce((sum, item) => sum + item.calories, 0)),
      totalDurationSeconds,
      totalReps,
      totalSets: dailyEntries.reduce((sum, item) => sum + item.sets, 0),
      averageAccuracy: accuracyItems.length
        ? Math.round(accuracyItems.reduce((sum, item) => sum + item.accuracy, 0) / accuracyItems.length)
        : 0
    };
  }, [dailyEntries]);

  const workoutDays = useMemo(() => new Set(entries.map((item) => item.date)).size, [entries]);
  const formattedDay = useMemo(() => new Date(`${selectedDate}T00:00:00`).toLocaleDateString("vi-VN"), [selectedDate]);

  return (
    <section className="page stack" style={{ gap: 24 }}>
      <div className="between">
        <div>
          <p className="page-eyebrow">Tổng quan hoạt động</p>
          <h1 className="page-title">Ngày {formattedDay}</h1>
          <p className="page-subtitle">Thống kê số lần lặp hợp lệ, thời lượng tập và điểm tư thế theo ngày đã chọn</p>
        </div>
        <div className="row" style={{ alignItems: "flex-end", gap: 8 }}>
          <label className="label" style={{ minWidth: 168 }}>
            Chọn ngày
            <input
              className="input mono"
              type="date"
              value={selectedDate}
              onChange={(e) => setSelectedDate(e.target.value)}
            />
          </label>
          <button className="btn secondary" onClick={load}>
            <RefreshCw size={16} strokeWidth={1.5} /> Làm mới
          </button>
        </div>
      </div>

      {error && <div className="notice error">{error}</div>}
      {loading && <div className="card muted">Đang tải dữ liệu tập luyện…</div>}

      {!loading && (
        <>
          <div className="grid">
            <div className="card col-3 kpi">
              <span className="kpi-label">Phiên tập trong ngày</span>
              <strong>{summary.totalWorkouts}</strong>
              <p className="metric-note">Tổng tích lũy {workoutDays} ngày có hoạt động</p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Tổng reps hoàn tất</span>
              <strong>{summary.totalReps}</strong>
              <p className="metric-note">
                {summary.totalSets} hiệp · thời lượng {formatDuration(summary.totalDurationSeconds)}
              </p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Điểm tư thế trung bình</span>
              <strong style={{ color: summary.averageAccuracy >= 85 ? "var(--success)" : "var(--text-strong)" }}>
                {summary.averageAccuracy}%
              </strong>
              <p className="metric-note">{accuracyDeltaNote(summary.averageAccuracy)}</p>
            </div>
            <div className="card col-3 kpi">
              <span className="kpi-label">Năng lượng tiêu hao</span>
              <strong>{summary.caloriesBurned} kcal</strong>
              <p className="metric-note">Tính theo MET và thời lượng từng bài</p>
            </div>
          </div>

          <div className="card stack">
            <div className="between">
              <div>
                <h2 className="card-title" style={{ marginBottom: 4 }}>Nhật ký phiên tập ({dailyEntries.length})</h2>
                <p className="metric-note">Mỗi phiên lưu kèm tỷ lệ rep đạt ngưỡng góc khớp và nhận xét kỹ thuật</p>
              </div>
              <Link href="/trueformcoach" className="btn secondary compact-btn">
                Mở AI Coach <ArrowRight size={15} strokeWidth={1.5} />
              </Link>
            </div>

            {dailyEntries.length > 0 ? (
              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th>Bài tập</th>
                      <th>Nguồn ghi</th>
                      <th>Reps / Hiệp</th>
                      <th>Thời lượng</th>
                      <th>Tiêu hao</th>
                      <th>Điểm tư thế</th>
                      <th>Ghi chú</th>
                    </tr>
                  </thead>
                  <tbody>
                    {dailyEntries.map((item) => {
                      const acc = Math.round(item.accuracy || 0);
                      const dotClass = acc >= 85 ? "ok" : acc >= 70 ? "active" : "warn";
                      return (
                        <tr key={item.key}>
                          <td style={{ color: "var(--text-strong)", fontWeight: 500 }}>{item.exerciseName}</td>
                          <td className="muted">{item.source === "analysis" ? "AI Coach" : "Thủ công"}</td>
                          <td className="mono">
                            {isTimeBasedExercise(item.exerciseName) ? "Giữ thời gian" : `${item.reps} / ${item.sets}`}
                          </td>
                          <td className="mono">{formatDuration(item.durationSeconds)}</td>
                          <td className="mono">{Number(item.calories || 0).toFixed(1)} kcal</td>
                          <td className="mono">
                            <span className="row" style={{ gap: 6 }}>
                              <span className={`status-dot ${dotClass}`} />
                              {acc}%
                            </span>
                          </td>
                          <td className="muted">{item.feedback || "Đã lưu kết quả"}</td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            ) : (
              <div className="card soft between">
                <span className="muted">Chưa có phiên tập nào trong ngày {formattedDay}</span>
                <Link href="/exercises" className="btn compact-btn">
                  Chọn bài tập
                </Link>
              </div>
            )}
          </div>
        </>
      )}
    </section>
  );
}
