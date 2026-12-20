"use client";

import { useEffect, useMemo, useState } from "react";
import { AlertTriangle, CheckCircle2, Plus, RefreshCw, Search, Trash2 } from "lucide-react";
import { api } from "@/services/api";
import type { Food, MedicalProfile, NutritionSummary, WorkoutAnalysis, WorkoutSession } from "@/lib/types";
import {
  buildNutritionCoach,
  dateInputValue,
  macroStatus,
  mealLabel,
  mealValue,
  MEAL_TYPES,
  pct,
  round,
  scoreLabel
} from "@/lib/nutritionCoach";
import type { MealKey } from "@/lib/nutritionCoach";

function defaultMealByHour(): MealKey {
  const h = new Date().getHours();
  if (h < 11) return 0;
  if (h < 15) return 1;
  if (h >= 17 && h < 22) return 2;
  return 3;
}

function messageClass(type: string) {
  if (type === "danger") return "notice error";
  if (type === "warning") return "notice warn";
  return "notice";
}

function formatDelta(value: number, unit: string) {
  if (value > 0) return `Còn ${round(value, unit === "kcal" ? 0 : 1)} ${unit} so với mục tiêu`;
  if (value < 0) return `Vượt ${round(Math.abs(value), unit === "kcal" ? 0 : 1)} ${unit} so với mục tiêu`;
  return `Đạt đúng mục tiêu ${unit}`;
}

export default function NutritionPage() {
  const [foods, setFoods] = useState<Food[]>([]);
  const [summary, setSummary] = useState<NutritionSummary | null>(null);
  const [profile, setProfile] = useState<MedicalProfile | null>(null);
  const [workouts, setWorkouts] = useState<WorkoutSession[]>([]);
  const [analyses, setAnalyses] = useState<WorkoutAnalysis[]>([]);
  const [search, setSearch] = useState("");
  const [date, setDate] = useState(dateInputValue());
  const [form, setForm] = useState<{ foodId: number; quantity: number; mealType: MealKey }>(() => ({
    foodId: 0,
    quantity: 1,
    mealType: defaultMealByHour()
  }));
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  async function load() {
    setError("");
    setLoading(true);
    try {
      const [foodItems, sum, p, w, a] = await Promise.all([
        api.nutrition.foods(search),
        api.nutrition.summary(date),
        api.profile.get().catch(() => null),
        api.workout.list().catch(() => [] as WorkoutSession[]),
        api.analysis.list().catch(() => [] as WorkoutAnalysis[])
      ]);
      setFoods(foodItems);
      setSummary(sum);
      setProfile(p);
      setWorkouts(w);
      setAnalyses(a);
      setForm((prev) => ({ ...prev, foodId: prev.foodId || foodItems[0]?.id || 0 }));
    } catch (err: any) {
      setError(err?.message || "Không tải được dữ liệu dinh dưỡng");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, [date]);

  const selectedFood = useMemo(() => foods.find((f) => f.id === form.foodId), [foods, form.foodId]);
  const coach = useMemo(
    () => buildNutritionCoach({ profile, summary, foods, date, workouts, analyses }),
    [profile, summary, foods, date, workouts, analyses]
  );

  async function logFood(custom?: { foodId: number; quantity?: number; mealType?: number }) {
    const payload = {
      foodId: custom?.foodId ?? form.foodId,
      quantity: custom?.quantity ?? form.quantity,
      mealType: custom?.mealType ?? form.mealType
    };
    if (!payload.foodId) return setError("Vui lòng chọn món ăn");
    if (payload.quantity <= 0) return setError("Số khẩu phần cần lớn hơn 0");
    setMessage("");
    setError("");
    try {
      await api.nutrition.log({ ...payload, date });
      setMessage("Đã lưu nhật ký bữa ăn");
      await load();
    } catch (err: any) {
      setError(err?.message || "Không lưu được bữa ăn");
    }
  }

  async function removeLog(id: number) {
    if (!confirm("Xóa món ăn này khỏi nhật ký?")) return;
    await api.nutrition.remove(id);
    await load();
  }

  async function changeLogMeal(id: number, nextMeal: MealKey) {
    setMessage("");
    setError("");
    try {
      await api.nutrition.update(id, { mealType: nextMeal });
      setSummary((prev) =>
        prev
          ? {
              ...prev,
              logs: prev.logs.map((item) => (item.id === id ? { ...item, mealType: nextMeal } : item))
            }
          : prev
      );
      setMessage(`Đã chuyển món sang ${MEAL_TYPES.find((m) => m.value === nextMeal)?.label || "bữa mới"}`);
    } catch (err: any) {
      setError(err?.message || "Không đổi được bữa ăn");
    }
  }

  const macroRows = [
    { label: "Calories", value: coach.totals.calories, target: coach.target.calories, min: coach.target.calories * 0.9, max: coach.target.calories * 1.1, unit: "kcal" },
    { label: "Protein", value: coach.totals.protein, target: coach.target.protein, min: coach.target.proteinMin, max: coach.target.proteinMax, unit: "g" },
    { label: "Carbs", value: coach.totals.carbs, target: coach.target.carbs, min: coach.target.carbsMin, max: coach.target.carbsMax, unit: "g" },
    { label: "Fat", value: coach.totals.fat, target: coach.target.fat, min: coach.target.fatMin, max: coach.target.fatMax, unit: "g" }
  ];

  return (
    <section className="page stack" style={{ gap: 24 }}>
      <div className="between">
        <div>
          <p className="page-eyebrow">Kiểm soát khẩu phần</p>
          <h1 className="page-title">Dinh dưỡng theo TDEE</h1>
          <p className="page-subtitle">Ghi nhận khẩu phần từng bữa và đối chiếu lượng calories, protein, carbs, fat với mục tiêu cơ thể</p>
        </div>
        <div className="row" style={{ alignItems: "flex-end", gap: 8 }}>
          <label className="label" style={{ minWidth: 168 }}>
            Ngày theo dõi
            <input className="input mono" type="date" value={date} onChange={(e) => setDate(e.target.value)} />
          </label>
          <button className="btn secondary" onClick={load}>
            <RefreshCw size={16} strokeWidth={1.5} /> Làm mới
          </button>
        </div>
      </div>

      {message && <div className="notice">{message}</div>}
      {error && <div className="notice error">{error}</div>}
      {loading && <div className="card muted">Đang tải dữ liệu dinh dưỡng…</div>}

      {!loading && (
        <>
          {(() => {
            const eaten = coach.totals.calories;
            const target = Math.max(1, coach.target.calories);
            const diff = Math.round(eaten - target); // >0: dư, <0: thiếu
            const ratio = eaten / target;
            const isOver = diff > Math.round(target * 0.05);
            const isSevereDeficit = ratio < 0.55;
            const isBalanced = !isOver && ratio >= 0.90;
            const isRedAlert = isOver || isSevereDeficit;

            const statusColor = isRedAlert ? "#e5484d" : isBalanced ? "#4cc38a" : "#d99b26";
            const bannerClass = isRedAlert ? "red-alert" : isBalanced ? "balanced" : "amber";
            const radius = 54;
            const circumference = 2 * Math.PI * radius;
            const arcLength = circumference * 0.75; // 270° gauge
            const clampedRatio = Math.max(0, Math.min(1, ratio));
            const dashOffset = arcLength * (1 - clampedRatio);

            return (
              <div className="card stack" style={{ gap: 16 }}>
                <div className={`nutrition-alert-banner ${bannerClass}`}>
                  <div className="row" style={{ gap: 10 }}>
                    {isRedAlert ? (
                      <AlertTriangle size={18} strokeWidth={1.8} style={{ color: "#ff7b80", flexShrink: 0 }} />
                    ) : (
                      <CheckCircle2 size={18} strokeWidth={1.6} style={{ color: statusColor, flexShrink: 0 }} />
                    )}
                    <div>
                      <strong style={{ color: isRedAlert ? "#ffb4b6" : "var(--text-strong)", fontSize: 15 }}>
                        {isOver
                          ? `Cảnh báo vượt ngưỡng: Đang dư +${diff} kcal`
                          : isBalanced
                            ? `Đã ăn đủ mục tiêu ngày (${Math.round(ratio * 100)}%)`
                            : `Cảnh báo thiếu năng lượng: Còn thiếu ${Math.abs(diff)} kcal`}
                      </strong>
                      <p className="metric-note" style={{ color: "var(--text)", marginTop: 2 }}>
                        {isOver
                          ? `Lượng ăn đã vượt ${Math.round((ratio - 1) * 100)}% so với mục tiêu ${target} kcal. Nên hạn chế tinh bột và dầu mỡ ở bữa tiếp theo.`
                          : isBalanced
                            ? "Lượng calories nạp vào đang nằm trong vùng cân bằng tối ưu (90% – 105% TDEE)."
                            : isSevereDeficit
                              ? `Mới đạt ${Math.round(ratio * 100)}% nhu cầu ngày (${eaten}/${target} kcal) — thiếu hụt lớn dễ gây mất cơ và mệt mỏi.`
                              : `Hãy bổ sung thêm khoảng ${Math.abs(diff)} kcal ở các bữa còn lại để đạt mốc TDEE.`}
                      </p>
                    </div>
                  </div>
                  <span
                    className="mono"
                    style={{
                      padding: "6px 12px",
                      borderRadius: 6,
                      fontWeight: 600,
                      fontSize: 14,
                      background: "rgba(6, 10, 20, 0.65)",
                      border: `1px solid ${statusColor}66`,
                      color: statusColor
                    }}
                  >
                    {diff >= 0 ? `Dư +${diff} kcal` : `Thiếu -${Math.abs(diff)} kcal`}
                  </span>
                </div>

                <div className="calorie-gauge-card">
                  <svg width="144" height="144" viewBox="0 0 144 144" aria-label="Đồng hồ năng lượng trong ngày">
                    <circle
                      cx="72"
                      cy="72"
                      r={radius}
                      fill="none"
                      stroke="rgba(147, 197, 253, 0.12)"
                      strokeWidth="11"
                      strokeDasharray={`${arcLength} ${circumference}`}
                      strokeLinecap="round"
                      transform="rotate(135 72 72)"
                    />
                    <circle
                      className="calorie-gauge-arc"
                      cx="72"
                      cy="72"
                      r={radius}
                      fill="none"
                      stroke={statusColor}
                      strokeWidth="11"
                      strokeDasharray={`${arcLength} ${circumference}`}
                      strokeDashoffset={dashOffset}
                      strokeLinecap="round"
                      transform="rotate(135 72 72)"
                    />
                    <text
                      x="72"
                      y="68"
                      textAnchor="middle"
                      fill={statusColor}
                      fontSize="22"
                      fontWeight="600"
                      fontFamily="var(--font-telemetry)"
                    >
                      {Math.round(ratio * 100)}%
                    </text>
                    <text x="72" y="88" textAnchor="middle" fill="var(--muted)" fontSize="11.5">
                      {isOver ? "Vượt mức" : isBalanced ? "Đạt chuẩn" : "Còn thiếu"}
                    </text>
                  </svg>

                  <div className="grid" style={{ width: "100%" }}>
                    <div className="card soft col-3 kpi" style={{ minHeight: 96, padding: 14 }}>
                      <span className="kpi-label">Mục tiêu TDEE</span>
                      <strong style={{ fontSize: 22 }}>{coach.target.calories} kcal</strong>
                      <p className="metric-note">{coach.target.goalLabel}</p>
                    </div>
                    <div className="card soft col-3 kpi" style={{ minHeight: 96, padding: 14 }}>
                      <span className="kpi-label">Đã ăn hôm nay</span>
                      <strong style={{ fontSize: 22 }}>{coach.totals.calories} kcal</strong>
                      <p className="metric-note" style={{ color: statusColor }}>
                        {diff >= 0 ? `Dư +${diff} kcal` : `Thiếu ${Math.abs(diff)} kcal`}
                      </p>
                    </div>
                    <div className="card soft col-3 kpi" style={{ minHeight: 96, padding: 14 }}>
                      <span className="kpi-label">Đạm (Protein)</span>
                      <strong style={{ fontSize: 22 }}>{coach.totals.protein}/{coach.target.protein}g</strong>
                      <p className="metric-note">{formatDelta(coach.remaining.protein, "g")}</p>
                    </div>
                    <div className="card soft col-3 kpi" style={{ minHeight: 96, padding: 14 }}>
                      <span className="kpi-label">Điểm cân bằng</span>
                      <strong style={{ fontSize: 22, color: coach.score >= 80 ? "var(--success)" : "var(--text-strong)" }}>
                        {coach.score}/100
                      </strong>
                      <p className="metric-note">Nước {coach.target.waterMl} ml</p>
                    </div>
                  </div>
                </div>
              </div>
            );
          })()}

          <div className="grid">
            <div className="card col-7 stack">
              <div className="between">
                <div>
                  <h2 className="card-title" style={{ marginBottom: 4 }}>Nhận xét khẩu phần trong ngày</h2>
                  <p className="metric-note">Tổng hợp từ hồ sơ TDEE, các bữa đã nạp và lượng vận động trong ngày</p>
                </div>
              </div>
              <div className="stack" style={{ gap: 10 }}>
                {coach.messages.map((item, index) => (
                  <div className={messageClass(item.type)} key={`${item.title}-${index}`}>
                    <strong style={{ fontWeight: 500, color: "var(--text-strong)" }}>{item.title}</strong>
                    <p className="metric-note" style={{ marginTop: 4, color: "var(--text)" }}>{item.text}</p>
                  </div>
                ))}
              </div>
              {coach.trainingMinutesToday > 0 && (
                <div className="card soft">
                  <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>Hoạt động tập luyện hôm nay</strong>
                  <p className="metric-note" style={{ marginTop: 4 }}>
                    Đã tập khoảng <span className="mono">{coach.trainingMinutesToday} phút</span>, tiêu hao ước tính{" "}
                    <span className="mono">{coach.trainingCaloriesToday} kcal</span>
                  </p>
                </div>
              )}
            </div>

            <div className="card col-5 stack">
              <h2 className="card-title" style={{ margin: 0 }}>Ghi bữa ăn</h2>
              <div className="form-grid">
                <label className="label">
                  Tìm món
                  <div className="row" style={{ gap: 6, flexWrap: "nowrap" }}>
                    <input
                      className="input"
                      value={search}
                      onChange={(e) => setSearch(e.target.value)}
                      onKeyDown={(e) => e.key === "Enter" && load()}
                      placeholder="Tìm món ăn"
                    />
                    <button type="button" className="btn secondary icon-only-btn" style={{ height: 36, width: 36 }} onClick={load} aria-label="Tìm món">
                      <Search size={16} strokeWidth={1.5} />
                    </button>
                  </div>
                </label>
                <label className="label">
                  Bữa ăn
                  <select
                    className="select"
                    value={form.mealType}
                    onChange={(e) => setForm({ ...form, mealType: mealValue(e.target.value) })}
                  >
                    {MEAL_TYPES.map((m) => (
                      <option key={m.value} value={m.value}>
                        {m.label}
                      </option>
                    ))}
                  </select>
                </label>
              </div>

              <label className="label">
                Chọn món từ danh mục
                <select
                  className="select"
                  value={form.foodId}
                  onChange={(e) => setForm({ ...form, foodId: Number(e.target.value) })}
                >
                  {foods.map((food) => (
                    <option key={food.id} value={food.id}>
                      {food.name}
                    </option>
                  ))}
                </select>
              </label>

              {selectedFood ? (
                <div className="card soft">
                  <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>{selectedFood.name}</strong>
                  <p className="metric-note mono" style={{ marginTop: 4 }}>
                    1 khẩu phần: {selectedFood.calories} kcal · P {selectedFood.protein}g · C {selectedFood.carbs}g · F {selectedFood.fat}g
                  </p>
                </div>
              ) : (
                <div className="notice warn">Chưa có món ăn phù hợp trong danh mục</div>
              )}

              <label className="label">
                Số khẩu phần
                <input
                  className="input mono"
                  type="number"
                  min="0.1"
                  step="0.1"
                  value={form.quantity}
                  onChange={(e) => setForm({ ...form, quantity: Number(e.target.value) })}
                />
              </label>

              <button className="btn full" onClick={() => logFood()}>
                <Plus size={16} strokeWidth={1.5} /> Lưu bữa ăn
              </button>
            </div>
          </div>

          <div className="grid">
            <div className="card col-6 stack">
              <h2 className="card-title" style={{ margin: 0 }}>Phân bổ Macro trong ngày</h2>
              {macroRows.map((x) => (
                <div key={x.label} className="macro-row">
                  <div className="macro-head">
                    <span>{x.label}</span>
                    <span className="mono">
                      {round(Number(x.value), x.unit === "kcal" ? 0 : 1)} / {round(x.target, 0)} {x.unit} ·{" "}
                      {macroStatus(Number(x.value), x.min, x.max)}
                    </span>
                  </div>
                  <div className="progress-bar">
                    <span style={{ ["--value" as any]: `${pct(Number(x.value), x.target)}%` }} />
                  </div>
                  <p className="metric-note mono">
                    Ngưỡng khuyến nghị: {round(x.min, 0)} – {round(x.max, 0)} {x.unit}
                  </p>
                </div>
              ))}
            </div>

            <div className="card col-6 stack">
              <h2 className="card-title" style={{ margin: 0 }}>Phân bổ theo bữa</h2>
              {coach.mealProgress.map((meal) => (
                <div className="macro-row" key={meal.value}>
                  <div className="macro-head">
                    <span>
                      {meal.label} <span className="muted small">· {meal.role}</span>
                    </span>
                    <span className="mono">
                      {meal.calories} / {meal.targetCalories} kcal
                    </span>
                  </div>
                  <div className="progress-bar">
                    <span
                      style={{
                        ["--value" as any]: `${meal.percent}%`,
                        background:
                          meal.status === "over"
                            ? "var(--warning)"
                            : meal.status === "balanced"
                              ? "var(--success)"
                              : "var(--brand)"
                      }}
                    />
                  </div>
                  <div className="between" style={{ gap: 8 }}>
                    <p className="metric-note">
                      {meal.status === "balanced"
                        ? "Đang cân bằng"
                        : meal.status === "missing"
                          ? `Thiếu khoảng ${Math.max(0, meal.delta)} kcal`
                          : `Vượt khoảng ${Math.abs(meal.delta)} kcal`}
                    </p>
                    {meal.logs.length > 0 && (
                      <span className="muted small">
                        {meal.logs.map((l) => `${l.foodName || l.food?.name || "Món ăn"} ×${l.quantity}`).join(", ")}
                      </span>
                    )}
                  </div>
                </div>
              ))}
            </div>
          </div>

          <div className="card stack">
            <div className="between">
              <div>
                <h2 className="card-title" style={{ marginBottom: 4 }}>Gợi ý bổ sung khẩu phần</h2>
                <p className="metric-note">Lựa chọn từ danh mục thực phẩm dựa trên lượng macro còn thiếu của ngày đang xem</p>
              </div>
            </div>
            <div className="grid">
              {coach.recommendations.map((item) => (
                <div className="card soft col-4 stack" key={item.food.id} style={{ gap: 10 }}>
                  <div>
                    <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>{item.food.name}</strong>
                    <p className="metric-note" style={{ marginTop: 4 }}>
                      {item.reason} · {item.suggestedQuantity} khẩu phần cho bữa {mealLabel(item.targetMeal)}
                    </p>
                  </div>
                  <div className="row small muted mono" style={{ gap: 10 }}>
                    <span>{item.food.calories} kcal</span>
                    <span>P {item.food.protein}g</span>
                    <span>C {item.food.carbs}g</span>
                    <span>F {item.food.fat}g</span>
                  </div>
                  <button
                    className="btn secondary compact-btn"
                    style={{ alignSelf: "start" }}
                    onClick={() => logFood({ foodId: item.food.id, quantity: item.suggestedQuantity, mealType: item.targetMeal })}
                  >
                    <Plus size={15} strokeWidth={1.5} /> Thêm vào bữa {mealLabel(item.targetMeal)}
                  </button>
                </div>
              ))}
              {!coach.recommendations.length && (
                <div className="notice warn col-12">Chưa có đủ dữ liệu món ăn trong danh mục để gợi ý</div>
              )}
            </div>
          </div>

          <div className="card stack">
            <h2 className="card-title" style={{ margin: 0 }}>Nhật ký món ăn trong ngày</h2>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>Món ăn</th>
                    <th>Bữa</th>
                    <th>Khẩu phần</th>
                    <th>Calories</th>
                    <th>Macro</th>
                    <th style={{ width: 60 }}></th>
                  </tr>
                </thead>
                <tbody>
                  {summary?.logs?.map((log) => (
                    <tr key={log.id}>
                      <td style={{ color: "var(--text-strong)", fontWeight: 500 }}>{log.foodName || log.food?.name}</td>
                      <td>
                        <select
                          className="select"
                          aria-label="Đổi bữa ăn"
                          style={{ height: 30, minHeight: 30, padding: "0 8px", width: 120, fontSize: 13 }}
                          value={mealValue(log.mealType)}
                          onChange={(e) => changeLogMeal(log.id, mealValue(e.target.value))}
                        >
                          {MEAL_TYPES.map((m) => (
                            <option key={m.value} value={m.value}>
                              {m.label}
                            </option>
                          ))}
                        </select>
                      </td>
                      <td className="mono">{log.quantity}</td>
                      <td className="mono">{Math.round(Number(log.calories || 0))} kcal</td>
                      <td className="mono muted">
                        P {round(Number(log.protein || 0), 1)}g · C {round(Number(log.carbs || 0), 1)}g · F {round(Number(log.fat || 0), 1)}g
                      </td>
                      <td>
                        <button className="btn danger icon-only-btn" onClick={() => removeLog(log.id)} aria-label="Xóa món">
                          <Trash2 size={15} strokeWidth={1.5} />
                        </button>
                      </td>
                    </tr>
                  ))}
                  {!summary?.logs?.length && (
                    <tr>
                      <td colSpan={6} className="muted">Chưa có món ăn nào được ghi trong ngày này</td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}
    </section>
  );
}
