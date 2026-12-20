import { apiFetch, jsonBody, toAssetUrl } from "@/services/api";

export type Joint = { x: number; y: number; score: number };
export type Frame = { sequence: number; timestampMs: number; width: number; height: number; points: Record<string, Joint> };
export type RepAlert = {
  repNumber: number;
  issueCode: string;
  peakAngle: number;
  targetAngle: number;
  message: string;
};
export type PoseStep = {
  sequence: number; timestampMs: number; phase: string; tracking: boolean;
  angleDegrees: number | null; completedReps: number; formOkReps: number;
  partialAttempts: number; feedbackCode: string | null;
  trackingMode?: "reps" | "time";
  holdSeconds?: number;
  goodHoldSeconds?: number;
  repAlerts?: RepAlert[];
};
export type Finished = {
  workoutId: number; analysisId: number; result: PoseStep; durationSeconds: number;
  caloriesBurned?: number; feedbackSummary?: string | null;
};
export type Fixture = { title: string; exercise: string; frames: Frame[] };
export type FeedPost = {
  id: number; content: string; imageUrl?: string | null; author: string; isMine: boolean; createdAt: string;
  updatedAt: string | null; liked: boolean; likeCount: number; commentCount: number;
  exerciseName: string | null; reps: number | null; durationSeconds: number | null;
};
export type Comment = { id: number; content: string; author: string; isMine: boolean; isSuggestion: boolean };
export type PageResult<T> = { items: T[]; nextBefore: number | null };

function post<T>(path: string, body?: unknown) {
  return apiFetch<T>(path, { method: "POST", body: jsonBody(body), signal: AbortSignal.timeout(12_000) });
}
export const coachApi = {
  start: (exerciseId: number) => post<{ sessionId: string }>("/pose-coach/sessions", { exerciseId }),
  send: (id: string, frame: Frame) => post<{ latest: PoseStep | null }>(`/pose-coach/sessions/${id}/frames`, { frames: [frame] }),
  sendBatch: (id: string, frames: Frame[]) => post<{ latest: PoseStep | null }>(`/pose-coach/sessions/${id}/frames`, { frames }),
  finish: (id: string) => post<Finished>(`/pose-coach/sessions/${id}/finish`),
  cancel: (id: string) => apiFetch<void>(`/pose-coach/sessions/${id}`, { method: "DELETE", signal: AbortSignal.timeout(5_000) }),
  replay: (fixture: Fixture) => post<{ summary: PoseStep; trackedFrames: number }>("/pose-coach/replay", { exercise: fixture.exercise, frames: fixture.frames }),
};
const feed = "/community/posts";
const cursor = (before?: number) => before ? `?before=${before}` : "";
export const communityApi = {
  list: (before?: number) => apiFetch<PageResult<FeedPost>>(`${feed}${cursor(before)}`),
  create: (content: string, analysisId: number | null) => post<{ id: number; imageUrl?: string | null }>(feed, { content, analysisId }),
  createWithImage: (formData: FormData) =>
    apiFetch<{ id: number; imageUrl?: string | null }>(`${feed}/upload`, {
      method: "POST",
      body: formData,
      signal: AbortSignal.timeout(30_000)
    }),
  edit: (id: number, content: string) => apiFetch<void>(`${feed}/${id}`, { method: "PUT", body: jsonBody({ content }) }),
  editWithImage: (id: number, formData: FormData) =>
    apiFetch<{ id: number; imageUrl?: string | null }>(`${feed}/${id}/upload`, {
      method: "PUT",
      body: formData,
      signal: AbortSignal.timeout(30_000)
    }),
  remove: (id: number) => apiFetch<void>(`${feed}/${id}`, { method: "DELETE" }),
  like: (id: number, liked: boolean) => apiFetch<void>(`${feed}/${id}/like`, { method: liked ? "DELETE" : "PUT" }),
  comments: (id: number, before?: number) => apiFetch<PageResult<Comment>>(`${feed}/${id}/comments${cursor(before)}`),
  comment: (id: number, content: string, isSuggestion: boolean) => post(`${feed}/${id}/comments`, { content, isSuggestion }),
  deleteComment: (id: number, commentId: number) => apiFetch<void>(`${feed}/${id}/comments/${commentId}`, { method: "DELETE" }),
};

function normalizeExerciseName(name: string) {
  return name
    .trim()
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/đ/g, "d")
    .replace(/[–—\-]+/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

export function coachKey(name: string): string | null {
  const n = normalizeExerciseName(name);
  switch (n) {
    case "squat": return "squat";
    case "push up":
    case "pushup":
    case "hit dat": return "pushup";
    case "plank": return "plank";
    case "bird dog":
    case "birddog": return "bird_dog";
    case "prone w raise":
    case "prone w": return "prone_w_raise";
    case "chong day tuong":
    case "wall pushup":
    case "wall push up": return "wall_pushup";
    case "chong day goi":
    case "knee pushup":
    case "knee push up": return "knee_pushup";
    case "cuon tay truoc":
    case "bicep curl":
    case "biceps curl": return "bicep_curl";
    case "duoi tay sau":
    case "tricep extension":
    case "triceps extension": return "tricep_extension";
    case "nang tay ngang":
    case "lateral raise": return "lateral_raise";
    case "truot tay tren tuong":
    case "wall slide":
    case "wall slides": return "wall_slide";
    case "dung len ngoi xuong":
    case "sit to stand":
    case "chair squat": return "sit_to_stand";
    case "nang hong":
    case "glute bridge":
    case "hip thrust": return "glute_bridge";
    case "dead bug":
    case "deadbug": return "dead_bug";
    case "plank goi":
    case "knee plank": return "knee_plank";
    default: return null;
  }
}

export function exerciseLocalAsset(name: string): string {
  const key = coachKey(name);
  return key ? `/exercises/${key}.png` : "";
}

export function resolveExerciseImage(name: string, imageUrl?: string | null): string {
  const resolved = toAssetUrl(imageUrl);
  if (resolved) return resolved;
  return exerciseLocalAsset(name);
}

export function exercisePlateColor(name: string): string {
  switch (coachKey(name)) {
    case "squat":
      return "#191919";
    case "pushup":
      return "#181818";
    case "prone_w_raise":
      return "#27292b";
    case "plank":
      return "#555555";
    default:
      return "#ffffff";
  }
}

export function isTimeBasedExercise(nameOrKey?: string | null): boolean {
  if (!nameOrKey) return false;
  const key = coachKey(nameOrKey) || nameOrKey.trim().toLowerCase();
  return key === "plank" || key === "knee_plank";
}

export function coachPrimaryJoint(key: string | null): "elbow" | "shoulder" | "hip" | "knee" {
  switch (key) {
    case "pushup":
    case "wall_pushup":
    case "knee_pushup":
    case "bicep_curl":
    case "tricep_extension":
      return "elbow";
    case "prone_w_raise":
    case "lateral_raise":
    case "wall_slide":
      return "shoulder";
    case "plank":
    case "knee_plank":
    case "bird_dog":
    case "glute_bridge":
    case "dead_bug":
      return "hip";
    case "squat":
    case "sit_to_stand":
    default:
      return "knee";
  }
}

export function poseLabel(phase?: string) {
  switch (phase) {
    case "waiting": return "Chờ tư thế bắt đầu";
    case "ready": return "Sẵn sàng";
    case "descending": return "Đang thực hiện";
    case "depth": return "Đã vào biên độ rep";
    case "holding": return "Đang giữ tư thế chuẩn";
    case "holding_warn": return "Đang giữ · Cần chỉnh thẳng trục";
    case "lost": return "Chưa thấy đủ khớp";
    default: return "Đang chờ dữ liệu";
  }
}
export function feedbackLabel(code?: string | null) {
  switch (code) {
    case "tracking_lost": return "Đưa toàn thân vào khung hình và kiểm tra ánh sáng.";
    case "review_alignment": return "Đã ghi nhận rep nhưng trục thân bị lệch — xem cảnh báo chi tiết từng rep bên dưới.";
    case "incomplete_range": return "Đã ghi nhận rep nhưng biên độ chưa đủ sâu — xem cảnh báo chi tiết từng rep bên dưới.";
    case "incomplete_range_and_alignment": return "Đã ghi nhận rep nhưng vừa thiếu biên độ vừa lệch trục — xem cảnh báo bên dưới.";
    case "rep_complete": return "Rep vừa hoàn tất đạt chuẩn kỹ thuật!";
    case "good_hold": return "Trục vai – hông thẳng ổn định, tiếp tục giữ tư thế để đốt calo!";
    default: return null;
  }
}
