"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import { Camera, ClipboardCheck, Dumbbell, Maximize2, Search, X } from "lucide-react";
import { api } from "@/services/api";
import { coachKey, exerciseLocalAsset, exercisePlateColor, isTimeBasedExercise, resolveExerciseImage } from "@/lib/dacn";
import type { Exercise } from "@/lib/types";

type MuscleGroupMeta = {
  key: string;
  viName: string;
  enName: string;
  subtitle: string;
  order: number;
};

const MUSCLE_GROUP_MAP: Record<string, MuscleGroupMeta> = {
  chest: {
    key: "Chest",
    viName: "Cơ ngực",
    enName: "Chest",
    subtitle: "Phát triển cơ ngực, vai trước và sức mạnh nhóm cơ đẩy thân trên",
    order: 1
  },
  back: {
    key: "Back",
    viName: "Cơ lưng & bả vai",
    enName: "Back",
    subtitle: "Tăng sức mạnh lưng trên, cơ xô và cải thiện tư thế mở vai",
    order: 2
  },
  legs: {
    key: "Legs",
    viName: "Cơ chân & mông",
    enName: "Legs",
    subtitle: "Xây dựng cơ đùi trước, đùi sau, vùng hông mông và nền tảng thân dưới",
    order: 3
  },
  shoulders: {
    key: "Shoulders",
    viName: "Cơ vai",
    enName: "Shoulders",
    subtitle: "Tăng độ linh hoạt và sự ổn định của khớp vai trước, giữa, sau",
    order: 4
  },
  arms: {
    key: "Arms",
    viName: "Cơ tay",
    enName: "Arms",
    subtitle: "Tập trung vào nhóm cơ gập tay trước (Biceps) và duỗi tay sau (Triceps)",
    order: 5
  },
  abs: {
    key: "Abs",
    viName: "Cơ bụng & core",
    enName: "Abs",
    subtitle: "Giữ ổn định trục cột sống – khung chậu và làm khỏe nhóm cơ lõi",
    order: 6
  }
};

function getMuscleMeta(category?: string | null): MuscleGroupMeta {
  const raw = (category || "").trim();
  const normalized = raw.toLowerCase();
  if (MUSCLE_GROUP_MAP[normalized]) return MUSCLE_GROUP_MAP[normalized];
  return {
    key: raw || "Other",
    viName: raw || "Nhóm tổng hợp",
    enName: raw || "General",
    subtitle: "Các bài vận động toàn thân và bổ trợ thể lực chung",
    order: 99
  };
}

export default function ExercisesPage() {
  const [exercises, setExercises] = useState<Exercise[]>([]);
  const [search, setSearch] = useState("");
  const [activeGroup, setActiveGroup] = useState<string>("ALL");
  const [logTarget, setLogTarget] = useState<Exercise | null>(null);
  const [previewImage, setPreviewImage] = useState<{ src: string; title: string; bg: string } | null>(null);
  const [logForm, setLogForm] = useState({ minutes: 10, holdSeconds: 60, reps: 12, sets: 3, accuracy: 0 });
  const [savingLog, setSavingLog] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  async function load() {
    setLoading(true);
    setError("");
    try {
      const items = await api.exercises.list();
      setExercises(items);
    } catch (err: any) {
      setError(err?.message || "Không tải được danh sách bài tập");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  const groupTabs = useMemo(() => {
    const counts = new Map<string, { meta: MuscleGroupMeta; count: number }>();
    for (const ex of exercises) {
      const meta = getMuscleMeta(ex.category);
      const existing = counts.get(meta.key);
      if (existing) existing.count += 1;
      else counts.set(meta.key, { meta, count: 1 });
    }
    return Array.from(counts.values()).sort((a, b) => a.meta.order - b.meta.order);
  }, [exercises]);

  const groupedSections = useMemo(() => {
    const keyword = search.trim().toLowerCase();
    const matched = exercises.filter((ex) => {
      const meta = getMuscleMeta(ex.category);
      if (activeGroup !== "ALL" && meta.key.toLowerCase() !== activeGroup.toLowerCase()) return false;
      if (!keyword) return true;
      return (
        ex.name.toLowerCase().includes(keyword) ||
        (ex.description || "").toLowerCase().includes(keyword) ||
        meta.viName.toLowerCase().includes(keyword) ||
        meta.enName.toLowerCase().includes(keyword)
      );
    });

    const map = new Map<string, { meta: MuscleGroupMeta; items: Exercise[] }>();
    for (const ex of matched) {
      const meta = getMuscleMeta(ex.category);
      const bucket = map.get(meta.key);
      if (bucket) bucket.items.push(ex);
      else map.set(meta.key, { meta, items: [ex] });
    }

    return Array.from(map.values()).sort((a, b) => a.meta.order - b.meta.order);
  }, [exercises, search, activeGroup]);

  const totalVisible = useMemo(
    () => groupedSections.reduce((sum, sec) => sum + sec.items.length, 0),
    [groupedSections]
  );

  async function saveWorkout(e: React.FormEvent) {
    e.preventDefault();
    if (!logTarget || savingLog) return;
    setSavingLog(true);
    setError("");
    setMessage("");
    try {
      const timeBased = isTimeBasedExercise(logTarget.name);
      const durationSeconds = timeBased
        ? Math.max(5, Number(logForm.holdSeconds) || 60)
        : Math.max(1, Number(logForm.minutes) || 1) * 60;
      const minutes = Math.max(1, Math.ceil(durationSeconds / 60));
      const calories = +((durationSeconds / 60) * (logTarget.caloriesPerMinute || 4)).toFixed(1);
      const res = await api.workout.log({
        exerciseId: logTarget.id,
        durationMinutes: minutes,
        durationInSeconds: durationSeconds,
        reps: timeBased ? 0 : Number(logForm.reps) || 0,
        sets: timeBased ? 1 : Number(logForm.sets) || 0,
        accuracyScore: Number(logForm.accuracy) || 0,
        caloriesBurned: calories,
        performedAt: new Date().toISOString()
      });
      setMessage(
        timeBased
          ? `Đã lưu phiên giữ ${logTarget.name} (${durationSeconds}s · ${Number(res.caloriesBurned).toFixed(1)} kcal)`
          : `Đã lưu phiên tập ${logTarget.name} (${Math.round(res.caloriesBurned)} kcal)`
      );
      setLogTarget(null);
    } catch (err: any) {
      setError(err?.message || "Không lưu được buổi tập");
    } finally {
      setSavingLog(false);
    }
  }

  return (
    <section className="page stack" style={{ gap: 24 }}>
      <div className="between" style={{ alignItems: "flex-end" }}>
        <div>
          <p className="page-eyebrow">Thư viện bài tập</p>
          <h1 className="page-title">Bài tập theo nhóm cơ</h1>
          <p className="page-subtitle">
            Phân chia theo 6 nhóm cơ chính để chọn bài phù hợp, xem chỉ số tiêu hao và mở bộ đo góc khớp AI Coach
          </p>
        </div>
        <span className="mono small muted">
          {groupTabs.length} nhóm cơ · {exercises.length} bài tập
        </span>
      </div>

      <div className="card exercise-filter-panel">
        <div className="exercise-search-box">
          <Search size={16} strokeWidth={1.5} className="exercise-search-icon" />
          <input
            className="input exercise-search-input"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Tìm bài tập hoặc nhóm cơ"
          />
          {search && (
            <button
              type="button"
              className="exercise-search-clear"
              onClick={() => setSearch("")}
              aria-label="Xóa từ khóa"
            >
              <X size={14} strokeWidth={1.5} />
            </button>
          )}
        </div>

        <div className="muscle-pills-bar" role="tablist" aria-label="Chọn nhóm cơ">
          <button
            type="button"
            role="tab"
            aria-selected={activeGroup === "ALL"}
            className={`muscle-pill ${activeGroup === "ALL" ? "active" : ""}`}
            onClick={() => setActiveGroup("ALL")}
          >
            <span>Tất cả</span>
            <span className="muscle-pill-count">{exercises.length}</span>
          </button>

          {groupTabs.map(({ meta, count }) => {
            const isActive = activeGroup.toLowerCase() === meta.key.toLowerCase();
            return (
              <button
                key={meta.key}
                type="button"
                role="tab"
                aria-selected={isActive}
                className={`muscle-pill ${isActive ? "active" : ""}`}
                onClick={() => setActiveGroup(meta.key)}
              >
                <span className={`status-dot ${isActive ? "active" : ""}`} />
                <span>{meta.viName}</span>
                <span className="muscle-pill-count">{count}</span>
              </button>
            );
          })}
        </div>
      </div>

      {message && (
        <div className="notice between">
          <span>{message}</span>
          <button type="button" className="btn ghost compact-btn" onClick={() => setMessage("")}>
            Đóng
          </button>
        </div>
      )}
      {error && <div className="notice error">{error}</div>}
      {loading && <div className="card muted">Đang tải danh mục bài tập…</div>}

      {!loading && totalVisible === 0 && (
        <div className="card muted" style={{ textAlign: "center", padding: 32 }}>
          Không tìm thấy bài tập khớp với bộ lọc hiện tại
        </div>
      )}

      {!loading &&
        groupedSections.map(({ meta, items }) => (
          <section key={meta.key} className="muscle-section">
            <div className="muscle-section-header">
              <div>
                <h2 className="muscle-section-title">{meta.viName}</h2>
                <p className="muscle-section-subtitle">{meta.subtitle}</p>
              </div>
              <span className="mono small muted">{items.length} bài tập</span>
            </div>

            <div className="muscle-exercise-grid">
              {items.map((exercise) => {
                const hasAiCoach = Boolean(coachKey(exercise.name));
                const timeBased = isTimeBasedExercise(exercise.name);
                const imgSrc = resolveExerciseImage(exercise.name, exercise.imageUrl);
                const fallbackSrc = exerciseLocalAsset(exercise.name);
                const plateBg = exercisePlateColor(exercise.name);
                return (
                  <article key={exercise.id} className="card exercise-item-card">
                    <div
                      className="exercise-visual-banner"
                      style={{ background: plateBg }}
                      role={imgSrc ? "button" : undefined}
                      tabIndex={imgSrc ? 0 : undefined}
                      onClick={() => imgSrc && setPreviewImage({ src: imgSrc, title: exercise.name, bg: plateBg })}
                      onKeyDown={(e) => {
                        if (imgSrc && (e.key === "Enter" || e.key === " ")) {
                          e.preventDefault();
                          setPreviewImage({ src: imgSrc, title: exercise.name, bg: plateBg });
                        }
                      }}
                    >
                      {imgSrc ? (
                        <>
                          <img
                            src={imgSrc}
                            alt={`Minh họa giải phẫu bài tập ${exercise.name}`}
                            loading="lazy"
                            onError={(e) => {
                              if (fallbackSrc && e.currentTarget.src !== window.location.origin + fallbackSrc) {
                                e.currentTarget.src = fallbackSrc;
                              }
                            }}
                          />
                          <span className="exercise-zoom-chip" aria-hidden="true">
                            <Maximize2 size={12} strokeWidth={1.7} /> Phóng to
                          </span>
                        </>
                      ) : (
                        <Dumbbell size={26} strokeWidth={1.5} />
                      )}
                    </div>

                    <div style={{ minWidth: 0 }}>
                      <div className="row" style={{ gap: 10, marginBottom: 6 }}>
                        <span className="muscle-mini-tag">{meta.viName}</span>
                        {hasAiCoach && (
                          <span className="muscle-mini-tag" style={{ color: "var(--text)" }}>
                            <span className="status-dot ok" /> {timeBased ? "Tính thời gian · Calo" : "Đếm reps · Đo góc 2D"}
                          </span>
                        )}
                      </div>
                      <h3 className="exercise-item-name">{exercise.name}</h3>
                    </div>

                    <p className="exercise-item-desc">
                      {exercise.description || "Bài tập rèn luyện nhóm cơ và kiểm soát chuyển động"}
                    </p>

                    <div className="exercise-item-footer">
                      <div className="exercise-item-stats">
                        <span>{exercise.caloriesPerMinute || 0} kcal/phút</span>
                        <span>MET {exercise.metValue || "—"}</span>
                      </div>

                      <div className="exercise-item-actions">
                        {hasAiCoach && (
                          <Link className="btn compact-btn" href={`/trueformcoach?exerciseId=${exercise.id}`}>
                            <Camera size={15} strokeWidth={1.5} /> AI Coach
                          </Link>
                        )}
                        <button
                          type="button"
                          className="btn secondary compact-btn"
                          onClick={() => {
                            setLogTarget(exercise);
                            setError("");
                          }}
                        >
                          <ClipboardCheck size={15} strokeWidth={1.5} /> Ghi tay
                        </button>
                      </div>
                    </div>
                  </article>
                );
              })}
            </div>
          </section>
        ))}

      {logTarget && (
        <div className="modal-backdrop" onClick={() => setLogTarget(null)}>
          <form
            className="card quick-log-modal stack"
            onClick={(e) => e.stopPropagation()}
            onSubmit={saveWorkout}
          >
            <div className="between">
              <div>
                <span className="muted small">Ghi nhật ký thủ công</span>
                <h3 className="card-title" style={{ margin: "2px 0 0" }}>
                  {logTarget.name}
                </h3>
              </div>
              <button
                type="button"
                className="btn ghost icon-only-btn"
                onClick={() => setLogTarget(null)}
                aria-label="Đóng"
              >
                <X size={16} strokeWidth={1.5} />
              </button>
            </div>

            <p className="muted small" style={{ margin: 0 }}>
              {getMuscleMeta(logTarget.category).viName} ·{" "}
              {isTimeBasedExercise(logTarget.name) ? "bài giữ thời gian (không đếm reps)" : "bài đếm reps"} · ước tính{" "}
              <span className="mono" style={{ color: "var(--text-strong)" }}>
                {isTimeBasedExercise(logTarget.name)
                  ? `${(((Math.max(5, Number(logForm.holdSeconds) || 60)) / 60) * (logTarget.caloriesPerMinute || 4)).toFixed(1)} kcal`
                  : `${Math.max(1, Number(logForm.minutes) || 1) * (logTarget.caloriesPerMinute || 5)} kcal`}
              </span>
            </p>

            {isTimeBasedExercise(logTarget.name) ? (
              <div className="form-grid">
                <label className="label">
                  Thời gian giữ tư thế (giây)
                  <input
                    className="input mono"
                    type="number"
                    min={5}
                    max={3600}
                    required
                    value={logForm.holdSeconds}
                    onChange={(e) => setLogForm({ ...logForm, holdSeconds: Number(e.target.value) })}
                  />
                </label>
                <label className="label">
                  Tự đánh giá độ thẳng trục (%)
                  <input
                    className="input mono"
                    type="number"
                    min={0}
                    max={100}
                    value={logForm.accuracy}
                    onChange={(e) => setLogForm({ ...logForm, accuracy: Number(e.target.value) })}
                  />
                </label>
              </div>
            ) : (
              <div className="form-grid">
                <label className="label">
                  Thời gian (phút)
                  <input
                    className="input mono"
                    type="number"
                    min={1}
                    required
                    value={logForm.minutes}
                    onChange={(e) => setLogForm({ ...logForm, minutes: Number(e.target.value) })}
                  />
                </label>
                <label className="label">
                  Số reps
                  <input
                    className="input mono"
                    type="number"
                    min={0}
                    value={logForm.reps}
                    onChange={(e) => setLogForm({ ...logForm, reps: Number(e.target.value) })}
                  />
                </label>
                <label className="label">
                  Số hiệp
                  <input
                    className="input mono"
                    type="number"
                    min={0}
                    value={logForm.sets}
                    onChange={(e) => setLogForm({ ...logForm, sets: Number(e.target.value) })}
                  />
                </label>
                <label className="label">
                  Tự đánh giá form (%)
                  <input
                    className="input mono"
                    type="number"
                    min={0}
                    max={100}
                    value={logForm.accuracy}
                    onChange={(e) => setLogForm({ ...logForm, accuracy: Number(e.target.value) })}
                  />
                </label>
              </div>
            )}

            <div className="between" style={{ marginTop: 4 }}>
              {coachKey(logTarget.name) ? (
                <Link className="btn ghost compact-btn" href={`/trueformcoach?exerciseId=${logTarget.id}`}>
                  <Camera size={15} strokeWidth={1.5} /> Mở AI Coach
                </Link>
              ) : (
                <span />
              )}
              <div className="row" style={{ gap: 8 }}>
                <button type="button" className="btn ghost compact-btn" onClick={() => setLogTarget(null)}>
                  Hủy
                </button>
                <button type="submit" className="btn compact-btn" disabled={savingLog}>
                  {savingLog ? "Đang lưu…" : "Lưu buổi tập"}
                </button>
              </div>
            </div>
          </form>
        </div>
      )}

      {previewImage && (
        <div className="lightbox-backdrop" onClick={() => setPreviewImage(null)}>
          <button
            type="button"
            className="lightbox-close"
            onClick={() => setPreviewImage(null)}
            aria-label="Đóng ảnh minh họa"
          >
            <X size={18} />
          </button>
          <img
            src={previewImage.src}
            alt={previewImage.title}
            onClick={(e) => e.stopPropagation()}
            style={{ background: previewImage.bg, padding: 12 }}
          />
        </div>
      )}
    </section>
  );
}
