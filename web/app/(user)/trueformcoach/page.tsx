"use client";

import Link from "next/link";
import { useEffect, useMemo, useRef, useState } from "react";
import type { PoseDetector } from "@tensorflow-models/pose-detection";
import { Camera, Film, Play, RefreshCw, RotateCcw, Square, Upload } from "lucide-react";
import { api } from "@/services/api";
import type { Exercise } from "@/lib/types";
import {
  coachApi,
  coachKey,
  coachPrimaryJoint,
  exerciseLocalAsset,
  exercisePlateColor,
  feedbackLabel,
  isTimeBasedExercise,
  poseLabel,
  resolveExerciseImage
} from "@/lib/dacn";
import type { Finished, Fixture, Frame, Joint, PoseStep } from "@/lib/dacn";

type Run = {
  stopped: boolean;
  id: string | null;
  stream: MediaStream | null;
  detector: PoseDetector | null;
  timer: ReturnType<typeof setTimeout> | null;
  job: Promise<void> | null;
  sequence: number;
  started: number;
  lastTimestampMs: number;
};

type Mode = "idle" | "requesting_permission" | "starting" | "live" | "stopped" | "saving" | "clip";
type CameraIssue = "none" | "permission_denied" | "no_camera" | "device_error";

type JointAnglesSummary = {
  elbowLeft: number | null;
  elbowRight: number | null;
  shoulderLeft: number | null;
  shoulderRight: number | null;
  hipLeft: number | null;
  hipRight: number | null;
  kneeLeft: number | null;
  kneeRight: number | null;
};

const EMPTY_ANGLES: JointAnglesSummary = {
  elbowLeft: null,
  elbowRight: null,
  shoulderLeft: null,
  shoulderRight: null,
  hipLeft: null,
  hipRight: null,
  kneeLeft: null,
  kneeRight: null
};

const SKELETON_EDGES: Array<[string, string]> = [
  ["left_shoulder", "right_shoulder"],
  ["left_hip", "right_hip"],
  ["left_shoulder", "left_elbow"],
  ["left_elbow", "left_wrist"],
  ["right_shoulder", "right_elbow"],
  ["right_elbow", "right_wrist"],
  ["left_shoulder", "left_hip"],
  ["right_shoulder", "right_hip"],
  ["left_hip", "left_knee"],
  ["left_knee", "left_ankle"],
  ["right_hip", "right_knee"],
  ["right_knee", "right_ankle"]
];

type AngleSpec = {
  key: "elbow" | "shoulder" | "hip" | "knee";
  shortLabel: string;
  a: string;
  vertex: string;
  c: string;
};

const ANGLE_SPECS: AngleSpec[] = [
  { key: "elbow", shortLabel: "Khuỷu", a: "shoulder", vertex: "elbow", c: "wrist" },
  { key: "shoulder", shortLabel: "Vai", a: "hip", vertex: "shoulder", c: "elbow" },
  { key: "hip", shortLabel: "Hông", a: "shoulder", vertex: "hip", c: "knee" },
  { key: "knee", shortLabel: "Gối", a: "hip", vertex: "knee", c: "ankle" }
];

const MIN_CONF = 0.35;

function calcAngleDegrees(a?: Joint, b?: Joint, c?: Joint): number | null {
  if (!a || !b || !c) return null;
  if (Math.min(a.score, b.score, c.score) < MIN_CONF) return null;
  const abx = a.x - b.x;
  const aby = a.y - b.y;
  const cbx = c.x - b.x;
  const cby = c.y - b.y;
  const magA = Math.hypot(abx, aby);
  const magC = Math.hypot(cbx, cby);
  if (magA < 1e-5 || magC < 1e-5) return null;
  const cos = Math.max(-1, Math.min(1, (abx * cbx + aby * cby) / (magA * magC)));
  return Math.round((Math.acos(cos) * 180) / Math.PI);
}

function extractJointAngles(points: Record<string, Joint>): JointAnglesSummary {
  return {
    elbowLeft: calcAngleDegrees(points.left_shoulder, points.left_elbow, points.left_wrist),
    elbowRight: calcAngleDegrees(points.right_shoulder, points.right_elbow, points.right_wrist),
    shoulderLeft: calcAngleDegrees(points.left_hip, points.left_shoulder, points.left_elbow),
    shoulderRight: calcAngleDegrees(points.right_hip, points.right_shoulder, points.right_elbow),
    hipLeft: calcAngleDegrees(points.left_shoulder, points.left_hip, points.left_knee),
    hipRight: calcAngleDegrees(points.right_shoulder, points.right_hip, points.right_knee),
    kneeLeft: calcAngleDegrees(points.left_hip, points.left_knee, points.left_ankle),
    kneeRight: calcAngleDegrees(points.right_hip, points.right_knee, points.right_ankle)
  };
}

function drawRoundedPill(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  w: number,
  h: number,
  r: number
) {
  const radius = Math.min(r, w / 2, h / 2);
  ctx.beginPath();
  ctx.moveTo(x + radius, y);
  ctx.arcTo(x + w, y, x + w, y + h, radius);
  ctx.arcTo(x + w, y + h, x, y + h, radius);
  ctx.arcTo(x, y + h, x, y, radius);
  ctx.arcTo(x, y, x + w, y, radius);
  ctx.closePath();
}

function drawPoseAndAngles(
  canvas: HTMLCanvasElement | null,
  points: Record<string, Joint>,
  w: number,
  h: number,
  exerciseMode: string | null,
  mirrorX = false
) {
  if (!canvas || !w || !h) return;
  if (canvas.width !== w || canvas.height !== h) {
    canvas.width = w;
    canvas.height = h;
  }
  const ctx = canvas.getContext("2d");
  if (!ctx) return;
  ctx.clearRect(0, 0, w, h);

  const pxOf = (p: Joint) => (mirrorX ? (1 - p.x) * w : p.x * w);
  const pyOf = (p: Joint) => p.y * h;

  const scale = Math.max(0.75, Math.min(2.2, Math.min(w, h) / 540));
  const lineW = Math.max(2.5, 3.6 * scale);
  const dotR = Math.max(4, 5.5 * scale);
  const arcR = Math.max(16, 23 * scale);

  // 1. Vẽ xương nối giữa các khớp
  ctx.lineCap = "round";
  ctx.lineJoin = "round";
  for (const [from, to] of SKELETON_EDGES) {
    const p = points[from];
    const q = points[to];
    if (!p || !q || Math.min(p.score, q.score) < MIN_CONF) continue;
    ctx.strokeStyle = "rgba(7, 8, 13, 0.78)";
    ctx.lineWidth = lineW + 2.5;
    ctx.beginPath();
    ctx.moveTo(pxOf(p), pyOf(p));
    ctx.lineTo(pxOf(q), pyOf(q));
    ctx.stroke();

    ctx.strokeStyle = "#3b82f6";
    ctx.lineWidth = lineW;
    ctx.beginPath();
    ctx.moveTo(pxOf(p), pyOf(p));
    ctx.lineTo(pxOf(q), pyOf(q));
    ctx.stroke();
  }

  // 2. Vẽ các điểm khớp
  for (const [name, p] of Object.entries(points)) {
    if (p.score < MIN_CONF) continue;
    if (name.includes("eye") || name.includes("ear")) continue;
    const px = pxOf(p);
    const py = pyOf(p);
    ctx.fillStyle = "#06152d";
    ctx.beginPath();
    ctx.arc(px, py, dotR + 2, 0, 2 * Math.PI);
    ctx.fill();

    ctx.fillStyle = "#eef0f5";
    ctx.strokeStyle = "#3b82f6";
    ctx.lineWidth = 1.8;
    ctx.beginPath();
    ctx.arc(px, py, dotR, 0, 2 * Math.PI);
    ctx.fill();
    ctx.stroke();
  }

  // 3. Tính và vẽ cung góc + nhãn độ (°) trực tiếp tại từng khớp (Khuỷu, Vai, Hông, Gối)
  const primaryJoint = coachPrimaryJoint(exerciseMode);
  const secondaryJoint = primaryJoint === "hip" ? "knee" : "hip";

  type CandidateBadge = {
    label: string;
    deg: number;
    vx: number;
    vy: number;
    ax: number;
    ay: number;
    cx: number;
    cy: number;
    isPrimary: boolean;
  };

  const badges: CandidateBadge[] = [];

  for (const spec of ANGLE_SPECS) {
    const leftA = points[`left_${spec.a}`];
    const leftV = points[`left_${spec.vertex}`];
    const leftC = points[`left_${spec.c}`];
    const leftDeg = calcAngleDegrees(leftA, leftV, leftC);

    const rightA = points[`right_${spec.a}`];
    const rightV = points[`right_${spec.vertex}`];
    const rightC = points[`right_${spec.c}`];
    const rightDeg = calcAngleDegrees(rightA, rightV, rightC);

    const isPrimary = spec.key === primaryJoint || spec.key === secondaryJoint;

    if (leftDeg !== null && rightDeg !== null && leftV && rightV) {
      const distPx = Math.hypot((leftV.x - rightV.x) * w, (leftV.y - rightV.y) * h);
      if (distPx < 44 * scale) {
        // Góc quay nghiêng/ngang: 2 bên trùng nhau -> hiển thị bên có độ tin cậy cao hơn để không đè chữ
        const leftConf = Math.min(leftA!.score, leftV.score, leftC!.score);
        const rightConf = Math.min(rightA!.score, rightV.score, rightC!.score);
        if (leftConf >= rightConf) {
          badges.push({
            label: spec.shortLabel,
            deg: leftDeg,
            vx: pxOf(leftV),
            vy: pyOf(leftV),
            ax: pxOf(leftA!),
            ay: pyOf(leftA!),
            cx: pxOf(leftC!),
            cy: pyOf(leftC!),
            isPrimary
          });
        } else {
          badges.push({
            label: spec.shortLabel,
            deg: rightDeg,
            vx: pxOf(rightV),
            vy: pyOf(rightV),
            ax: pxOf(rightA!),
            ay: pyOf(rightA!),
            cx: pxOf(rightC!),
            cy: pyOf(rightC!),
            isPrimary
          });
        }
        continue;
      }
    }

    if (leftDeg !== null && leftV && leftA && leftC) {
      badges.push({
        label: rightDeg !== null ? `${spec.shortLabel} T` : spec.shortLabel,
        deg: leftDeg,
        vx: pxOf(leftV),
        vy: pyOf(leftV),
        ax: pxOf(leftA),
        ay: pyOf(leftA),
        cx: pxOf(leftC),
        cy: pyOf(leftC),
        isPrimary
      });
    }
    if (rightDeg !== null && rightV && rightA && rightC) {
      badges.push({
        label: leftDeg !== null ? `${spec.shortLabel} P` : spec.shortLabel,
        deg: rightDeg,
        vx: pxOf(rightV),
        vy: pyOf(rightV),
        ax: pxOf(rightA),
        ay: pyOf(rightA),
        cx: pxOf(rightC),
        cy: pyOf(rightC),
        isPrimary
      });
    }
  }

  const fontSize = Math.round(Math.max(11, 12.5 * scale));
  ctx.font = `500 ${fontSize}px "JetBrains Mono", ui-monospace, monospace`;
  ctx.textBaseline = "middle";

  for (const item of badges) {
    // Vẽ cung quạt biểu diễn góc tại khớp
    const ang1 = Math.atan2(item.ay - item.vy, item.ax - item.vx);
    const ang2 = Math.atan2(item.cy - item.vy, item.cx - item.vx);
    let diff = ang2 - ang1;
    while (diff <= -Math.PI) diff += 2 * Math.PI;
    while (diff > Math.PI) diff -= 2 * Math.PI;
    const startAng = diff >= 0 ? ang1 : ang2;
    const endAng = diff >= 0 ? ang1 + diff : ang2 - diff;

    const accent = item.isPrimary ? "#4cc38a" : "#3b82f6";
    const fillArc = item.isPrimary ? "rgba(76, 195, 138, 0.22)" : "rgba(59, 130, 246, 0.16)";

    ctx.beginPath();
    ctx.moveTo(item.vx, item.vy);
    ctx.arc(item.vx, item.vy, arcR, startAng, endAng);
    ctx.closePath();
    ctx.fillStyle = fillArc;
    ctx.fill();

    ctx.beginPath();
    ctx.arc(item.vx, item.vy, arcR, startAng, endAng);
    ctx.strokeStyle = accent;
    ctx.lineWidth = Math.max(2, 2.4 * scale);
    ctx.stroke();

    // Đặt nhãn số đo góc (°) lệch ra phía ngoài đỉnh khớp để không che điểm khớp
    const midAng = startAng + Math.abs(diff) / 2;
    const offsetDist = arcR + 18 * scale;
    const text = `${item.label} ${item.deg}°`;
    const textW = ctx.measureText(text).width;
    const padX = 7 * scale;
    const pillW = textW + padX * 2;
    const pillH = fontSize + 9 * scale;

    let boxX = item.vx - Math.cos(midAng) * offsetDist - pillW / 2;
    let boxY = item.vy - Math.sin(midAng) * offsetDist - pillH / 2;
    boxX = Math.max(6, Math.min(w - pillW - 6, boxX));
    boxY = Math.max(6, Math.min(h - pillH - 6, boxY));

    drawRoundedPill(ctx, boxX, boxY, pillW, pillH, 5);
    ctx.fillStyle = "rgba(7, 8, 13, 0.9)";
    ctx.fill();
    ctx.lineWidth = 1.2;
    ctx.strokeStyle = accent;
    ctx.stroke();

    ctx.fillStyle = item.isPrimary ? "#86efac" : "#eef0f5";
    ctx.fillText(text, boxX + padX, boxY + pillH / 2 + 0.5);
  }
}

function clearCanvas(canvas: HTMLCanvasElement | null) {
  if (!canvas) return;
  const ctx = canvas.getContext("2d");
  ctx?.clearRect(0, 0, canvas.width, canvas.height);
}

function stopCamera(run: Run) {
  run.stopped = true;
  if (run.timer !== null) clearTimeout(run.timer);
  run.stream?.getTracks().forEach((track) => track.stop());
  run.stream = null;
}

async function loadDetector(): Promise<PoseDetector> {
  const tf = await import("@tensorflow/tfjs");
  await import("@tensorflow/tfjs-backend-webgl");
  try {
    if (!(await tf.setBackend("webgl"))) await tf.setBackend("cpu");
  } catch {
    await tf.setBackend("cpu");
  }
  await tf.ready();
  const pd = await import("@tensorflow-models/pose-detection");
  return pd.createDetector(pd.SupportedModels.MoveNet, {
    modelType: pd.movenet.modelType.SINGLEPOSE_LIGHTNING,
    enableSmoothing: false
  });
}

function pointsOf(poses: Awaited<ReturnType<PoseDetector["estimatePoses"]>>, width: number, height: number) {
  const points: Record<string, Joint> = {};
  for (const p of poses[0]?.keypoints ?? []) {
    if (!p.name || !Number.isFinite(p.x) || !Number.isFinite(p.y)) continue;
    const clamp = (n: number) => Math.max(0, Math.min(1, n));
    points[p.name] = { x: clamp(p.x / width), y: clamp(p.y / height), score: clamp(p.score ?? 0) };
  }
  return points;
}

function mediaEvent(media: HTMLVideoElement, event: string, change: () => void) {
  return new Promise<void>((resolve, reject) => {
    const timer = window.setTimeout(() => settle(new Error("Đọc video quá lâu.")), 8000);
    function settle(error?: Error) {
      window.clearTimeout(timer);
      media.removeEventListener(event, success);
      media.removeEventListener("error", failure);
      if (error) reject(error);
      else resolve();
    }
    const success = () => settle();
    const failure = () => settle(new Error("Không đọc được định dạng video."));
    media.addEventListener(event, success);
    media.addEventListener("error", failure);
    try {
      change();
    } catch {
      failure();
    }
  });
}

function nextPaint(): Promise<void> {
  return new Promise((resolve) => requestAnimationFrame(() => resolve()));
}

function disposeDetector(run: Run) {
  const detector = run.detector;
  run.detector = null;
  detector?.dispose();
}

function classifyCameraError(e: unknown): { issue: CameraIssue; text: string } {
  if (e instanceof DOMException) {
    switch (e.name) {
      case "NotAllowedError":
      case "PermissionDeniedError":
        return {
          issue: "permission_denied",
          text: "Quyền truy cập camera bị từ chối. Hãy cho phép quyền Camera trên thanh địa chỉ trình duyệt rồi thử lại."
        };
      case "NotFoundError":
      case "DevicesNotFoundError":
        return {
          issue: "no_camera",
          text: "Không tìm thấy thiết bị camera. Kiểm tra kết nối webcam hoặc dùng tính năng tải video lên để chấm."
        };
      case "NotReadableError":
      case "TrackStartError":
        return {
          issue: "device_error",
          text: "Camera đang bị ứng dụng hoặc tab khác sử dụng. Hãy đóng ứng dụng đó rồi thử lại."
        };
      case "SecurityError":
        return {
          issue: "device_error",
          text: "Trình duyệt chặn camera do kết nối không an toàn. Cần mở qua localhost hoặc HTTPS."
        };
      case "OverconstrainedError":
        return {
          issue: "device_error",
          text: "Camera không hỗ trợ cấu hình khung hình yêu cầu."
        };
    }
  }
  return {
    issue: "device_error",
    text: e instanceof Error ? e.message : "Đã xảy ra lỗi. Vui lòng thử lại."
  };
}

async function openCameraStream(facingMode: "user" | "environment"): Promise<MediaStream> {
  try {
    return await navigator.mediaDevices.getUserMedia({
      video: { width: { ideal: 640 }, height: { ideal: 480 }, facingMode: { ideal: facingMode } },
      audio: false
    });
  } catch (e) {
    if (
      e instanceof DOMException &&
      (e.name === "OverconstrainedError" || e.name === "ConstraintNotSatisfiedError" || e.name === "NotFoundError")
    ) {
      return navigator.mediaDevices.getUserMedia({ video: true, audio: false });
    }
    throw e;
  }
}

function pickSideAngle(left: number | null, right: number | null): string {
  if (left !== null && right !== null) return `${left}° / ${right}°`;
  if (left !== null) return `${left}°`;
  if (right !== null) return `${right}°`;
  return "—";
}

const message = (e: unknown) => (e instanceof Error ? e.message : "Đã xảy ra lỗi. Vui lòng thử lại.");

export default function CoachPage() {
  const video = useRef<HTMLVideoElement | null>(null);
  const canvas = useRef<HTMLCanvasElement | null>(null);
  const runRef = useRef<Run | null>(null);
  const clipUrlRef = useRef<string | null>(null);
  const mounted = useRef(false);

  const [exercises, setExercises] = useState<Exercise[]>([]);
  const [exerciseId, setExerciseId] = useState(0);
  const [mode, setMode] = useState<Mode>("idle");
  const [facingMode, setFacingMode] = useState<"user" | "environment">("user");
  const [cameraIssue, setCameraIssue] = useState<CameraIssue>("none");
  const [ratio, setRatio] = useState("16 / 9");
  const [latest, setLatest] = useState<PoseStep | null>(null);
  const [jointAngles, setJointAngles] = useState<JointAnglesSummary>(EMPTY_ANGLES);
  const [saved, setSaved] = useState<Finished | null>(null);
  const [error, setError] = useState("");
  const [clip, setClip] = useState<File | null>(null);
  const [hasVideoLoaded, setHasVideoLoaded] = useState(false);
  const [clipProgress, setClipProgress] = useState(0);
  const [clipTimeLabel, setClipTimeLabel] = useState("");
  const [replayBusy, setReplayBusy] = useState(false);
  const [replay, setReplay] = useState<{ summary: PoseStep; trackedFrames: number } | null>(null);

  const selectedExercise = useMemo(() => exercises.find((x) => x.id === exerciseId) ?? null, [exercises, exerciseId]);
  const activeCoachKey = useMemo(() => (selectedExercise ? coachKey(selectedExercise.name) : null), [selectedExercise]);
  const isTimeBased = useMemo(
    () => isTimeBasedExercise(activeCoachKey) || latest?.trackingMode === "time",
    [activeCoachKey, latest?.trackingMode]
  );
  const liveHoldSeconds = latest?.holdSeconds ?? 0;
  const liveGoodHoldSeconds = latest?.goodHoldSeconds ?? 0;
  const liveHoldCalories = useMemo(() => {
    const kcalPerMin = selectedExercise?.caloriesPerMinute || 4;
    return +(kcalPerMin * (liveHoldSeconds / 60)).toFixed(1);
  }, [selectedExercise?.caloriesPerMinute, liveHoldSeconds]);
  const repAlerts = latest?.repAlerts ?? [];
  const primaryJointKey = useMemo(() => coachPrimaryJoint(activeCoachKey), [activeCoachKey]);
  const parsedGuide = useMemo(() => {
    if (!selectedExercise) return null;
    try {
      const cfg = selectedExercise.aiConfig ? JSON.parse(selectedExercise.aiConfig) : null;
      const angles = selectedExercise.poseAngles ? JSON.parse(selectedExercise.poseAngles) : null;
      return {
        metric: angles?.metric || cfg?.metricName || "",
        instruction: cfg?.instruction || selectedExercise.description || "",
        alignment: angles?.alignment || "",
        readyAngle: cfg?.readyAngle ?? angles?.readyAngle ?? null,
        targetAngle: cfg?.targetAngle ?? angles?.targetAngle ?? null,
        movement: cfg?.movement || ""
      };
    } catch {
      return null;
    }
  }, [selectedExercise]);
  const activeCoachKeyRef = useRef<string | null>(null);
  activeCoachKeyRef.current = activeCoachKey;
  const facingModeRef = useRef<"user" | "environment">(facingMode);
  facingModeRef.current = facingMode;

  function releaseClipUrl() {
    if (clipUrlRef.current) {
      URL.revokeObjectURL(clipUrlRef.current);
      clipUrlRef.current = null;
    }
  }

  useEffect(() => {
    mounted.current = true;
    let live = true;
    api.exercises
      .list()
      .then((rows) => {
        if (!live) return;
        const supported = rows.filter((x) => coachKey(x.name));
        const id = Number(new URLSearchParams(window.location.search).get("exerciseId"));
        setExercises(supported);
        setExerciseId(supported.find((x) => x.id === id)?.id ?? supported[0]?.id ?? 0);
      })
      .catch((e) => {
        if (live) setError(message(e));
      });
    return () => {
      live = false;
      mounted.current = false;
      const run = runRef.current;
      runRef.current = null;
      if (run) {
        stopCamera(run);
        void (run.job ?? Promise.resolve()).finally(() => disposeDetector(run));
        if (run.id) void coachApi.cancel(run.id).catch(() => {});
      }
      releaseClipUrl();
    };
  }, []);

  async function handleSelectClip(file: File | null) {
    setClip(file);
    setSaved(null);
    setError("");
    setClipProgress(0);
    setClipTimeLabel("");
    clearCanvas(canvas.current);
    setJointAngles(EMPTY_ANGLES);

    const v = video.current;
    releaseClipUrl();
    if (!file || !v) {
      if (v) {
        v.removeAttribute("src");
        v.load();
      }
      setHasVideoLoaded(false);
      return;
    }

    const url = URL.createObjectURL(file);
    clipUrlRef.current = url;
    v.srcObject = null;
    try {
      await mediaEvent(v, "loadeddata", () => {
        v.src = url;
      });
      v.pause();
      v.currentTime = 0;
      if (v.videoWidth && v.videoHeight) {
        setRatio(`${v.videoWidth} / ${v.videoHeight}`);
      }
      setHasVideoLoaded(true);
    } catch (e) {
      setHasVideoLoaded(false);
      setError(message(e));
    }
  }

  function tick(run: Run) {
    if (run.stopped || runRef.current !== run) return;
    run.job = (async () => {
      const streamVideo = video.current;
      if (!streamVideo || !streamVideo.videoWidth || streamVideo.readyState < 2 || !run.detector || !run.id) return;
      const timestampMs = Math.max(run.lastTimestampMs + 1, Math.round(performance.now() - run.started));
      if (timestampMs >= 595_000) {
        stopCamera(run);
        setMode("stopped");
        return;
      }
      run.lastTimestampMs = timestampMs;
      const width = streamVideo.videoWidth;
      const height = streamVideo.videoHeight;
      const poses = await run.detector.estimatePoses(streamVideo, { flipHorizontal: false });
      if (run.stopped) return;
      const points = pointsOf(poses, width, height);
      drawPoseAndAngles(canvas.current, points, width, height, activeCoachKeyRef.current, facingModeRef.current === "user");
      if (mounted.current) setJointAngles(extractJointAngles(points));
      const frame: Frame = { sequence: run.sequence++, timestampMs, width, height, points };
      const response = await coachApi.send(run.id, frame);
      if (runRef.current === run && mounted.current) {
        setLatest(response.latest);
        setError("");
      }
    })()
      .catch((e) => {
        if (runRef.current === run && !run.stopped) setError(message(e));
      })
      .finally(() => {
        run.job = null;
        if (!run.stopped) run.timer = setTimeout(() => tick(run), 75);
      });
  }

  async function start() {
    if (runRef.current || !exerciseId) return;
    if (!window.isSecureContext || !navigator.mediaDevices?.getUserMedia) {
      setCameraIssue("device_error");
      setError("Camera trình duyệt cần chạy qua localhost hoặc HTTPS.");
      return;
    }
    const run: Run = { stopped: false, id: null, stream: null, detector: null, timer: null, job: null, sequence: 0, started: 0, lastTimestampMs: -1 };
    runRef.current = run;
    setMode("requesting_permission");
    setCameraIssue("none");
    setError("");
    setLatest(null);
    setSaved(null);
    setJointAngles(EMPTY_ANGLES);
    clearCanvas(canvas.current);

    try {
      if (navigator.permissions?.query) {
        try {
          const perm = await navigator.permissions.query({ name: "camera" as PermissionName });
          if (perm.state === "denied") {
            throw new DOMException("Camera permission denied", "NotAllowedError");
          }
        } catch (permErr) {
          if (permErr instanceof DOMException && permErr.name === "NotAllowedError") throw permErr;
        }
      }

      run.stream = await openCameraStream(facingMode);
      if (run.stopped || !video.current) {
        throw new Error("Đã hủy mở camera.");
      }

      releaseClipUrl();
      setHasVideoLoaded(false);
      setMode("starting");
      video.current.pause();
      video.current.removeAttribute("src");
      video.current.load();
      video.current.srcObject = run.stream;
      await video.current.play();
      if (video.current.readyState < 1 && !video.current.videoWidth) {
        await mediaEvent(video.current, "loadedmetadata", () => {});
      }
      if (run.stopped || !video.current) {
        throw new Error("Đã hủy mở camera.");
      }

      setRatio(`${video.current.videoWidth || 640} / ${video.current.videoHeight || 480}`);
      run.detector = await loadDetector();
      if (run.stopped) {
        throw new Error("Đã hủy mở camera.");
      }
      run.id = (await coachApi.start(exerciseId)).sessionId;
      if (run.stopped) {
        throw new Error("Đã hủy mở camera.");
      }
      run.started = performance.now();
      setMode("live");
      tick(run);
    } catch (e) {
      stopCamera(run);
      if (video.current) video.current.srcObject = null;
      disposeDetector(run);
      if (run.id) void coachApi.cancel(run.id).catch(() => {});
      if (runRef.current === run) {
        runRef.current = null;
        if (mounted.current) {
          const classified = classifyCameraError(e);
          setCameraIssue(classified.issue);
          setError(classified.text);
          setMode("idle");
        }
      }
    }
  }

  async function end(save: boolean) {
    const run = runRef.current;
    if (!run || mode === "saving") return;
    setMode("saving");
    setError("");
    stopCamera(run);
    if (video.current) video.current.srcObject = null;
    await run.job;
    disposeDetector(run);
    try {
      if (run.id) {
        if (save) {
          const result = await coachApi.finish(run.id);
          if (mounted.current) {
            setSaved(result);
            setLatest(result.result);
          }
        } else {
          await coachApi.cancel(run.id);
        }
      }
      if (runRef.current === run) {
        runRef.current = null;
        setMode("idle");
      }
    } catch (e) {
      if (runRef.current === run) {
        setError(message(e));
        setMode("stopped");
      }
    }
  }

  async function analyzeClip() {
    const player = video.current;
    if (!clip || !player || runRef.current || !exerciseId || replayBusy) return;
    if (clip.size > 150 * 1024 * 1024) {
      setError("Chọn clip tối đa 150 MB và 2 phút.");
      return;
    }
    const run: Run = { stopped: false, id: null, stream: null, detector: null, timer: null, job: null, sequence: 0, started: 0, lastTimestampMs: -1 };
    runRef.current = run;
    setMode("clip");
    setClipProgress(0);
    setError("");
    setSaved(null);
    setLatest(null);
    setJointAngles(EMPTY_ANGLES);

    // Phát và phân tích trực tiếp trên thẻ <video ref={video}> hiển thị trong khung hình
    player.srcObject = null;
    player.muted = true;
    player.playsInline = true;
    if (!clipUrlRef.current) {
      clipUrlRef.current = URL.createObjectURL(clip);
    }
    const activeUrl = clipUrlRef.current;

    run.job = (async () => {
      let didSave = false;
      try {
        if (player.src !== activeUrl || player.readyState < 2) {
          await mediaEvent(player, "loadeddata", () => {
            player.src = activeUrl;
          });
        }
        player.pause();
        setHasVideoLoaded(true);

        if (run.stopped) return;
        if (!Number.isFinite(player.duration) || player.duration < 1 || player.duration > 120 || !player.videoWidth) {
          throw new Error("Chọn clip có thời lượng từ 1 giây đến 2 phút.");
        }

        const width = player.videoWidth;
        const height = player.videoHeight;
        setRatio(`${width} / ${height}`);

        run.detector = await loadDetector();
        if (run.stopped) return;
        run.id = (await coachApi.start(exerciseId)).sessionId;
        if (run.stopped) return;

        const frames: Frame[] = [];
        const sampleEveryMs = 100;
        const endMs = Math.floor(player.duration * 1000);
        const totalSec = (endMs / 1000).toFixed(1);

        for (let t = 0; t < endMs && !run.stopped; t += sampleEveryMs) {
          const targetSec = Math.min(Math.max(0, player.duration - 0.05), t / 1000);
          if (Math.abs(player.currentTime - targetSec) > 0.005) {
            await mediaEvent(player, "seeked", () => {
              player.currentTime = targetSec;
            });
          }
          if (run.stopped) break;

          const poses = await run.detector.estimatePoses(player, { flipHorizontal: false });
          if (run.stopped) break;

          const points = pointsOf(poses, width, height);
          // Vẽ ngay khung xương + góc khớp lên video ở từng frame đang chấm
          drawPoseAndAngles(canvas.current, points, width, height, activeCoachKeyRef.current);

          if (mounted.current && !run.stopped) {
            setJointAngles(extractJointAngles(points));
            setClipProgress(Math.min(99, Math.round(((t + sampleEveryMs) / endMs) * 100)));
            setClipTimeLabel(`${targetSec.toFixed(1)}s / ${totalSec}s`);
          }

          frames.push({ sequence: run.sequence++, timestampMs: t, width, height, points });

          if (frames.length === 8 || t + sampleEveryMs >= endMs) {
            const response = await coachApi.sendBatch(run.id, frames);
            frames.length = 0;
            if (mounted.current && !run.stopped) {
              setLatest(response.latest);
            }
          }

          // Nhường 1 nhịp paint để trình duyệt hiển thị mượt từng khung hình video + góc khớp
          await nextPaint();
        }

        if (run.stopped) return;
        const result = await coachApi.finish(run.id);
        didSave = true;
        if (mounted.current) {
          setClipProgress(100);
          setSaved(result);
          setLatest(result.result);
        }
      } catch (e) {
        if (mounted.current && !run.stopped) setError(message(e));
      } finally {
        if (run.id && !didSave) await coachApi.cancel(run.id).catch(() => {});
        disposeDetector(run);
        if (runRef.current === run) {
          runRef.current = null;
          setMode("idle");
        }
      }
    })();

    await run.job;
  }

  async function tryReplay() {
    setReplayBusy(true);
    setReplay(null);
    setError("");
    try {
      const response = await fetch("/pose_fixtures.json");
      if (!response.ok) throw new Error("Không tìm thấy dữ liệu mẫu.");
      const fixtures = (await response.json()) as Fixture[];
      const item = fixtures.find((x) => x.exercise === "squat");
      if (!item) throw new Error("Không có ca Squat.");
      setReplay(await coachApi.replay(item));
    } catch (e) {
      setError(message(e));
    } finally {
      setReplayBusy(false);
    }
  }

  const hint = feedbackLabel(latest?.feedbackCode);
  const idleMessage =
    cameraIssue === "permission_denied"
      ? "Quyền camera bị từ chối"
      : cameraIssue === "no_camera"
        ? "Không tìm thấy camera"
        : cameraIssue === "device_error"
          ? "Không thể kết nối camera"
          : "Camera đang tắt · Bấm Bắt đầu camera hoặc chọn video bên dưới để phân tích";

  return (
    <div className="page">
      <p className="page-eyebrow">Đo góc khớp 2D</p>
      <h1 className="page-title">AI Coach</h1>
      <p className="page-subtitle">
        Đặt camera ngang thân người hoặc tải video buổi tập lên để hệ thống đo góc khớp trực tiếp và đếm số rep đạt biên độ
      </p>

      <div className="coach-grid" style={{ marginTop: 20 }}>
        <section className="card">
          <div className="between" style={{ gap: 12 }}>
            <label htmlFor="coach-exercise" className="label" style={{ flex: 1 }}>
              Chọn bài tập
              <select
                id="coach-exercise"
                className="select"
                value={exerciseId}
                disabled={mode !== "idle"}
                onChange={(e) => setExerciseId(Number(e.target.value))}
              >
                {!exercises.length && <option value={0}>Chưa tải được danh sách bài tập</option>}
                {exercises.map((x) => (
                  <option key={x.id} value={x.id}>
                    {x.name}{x.category ? ` (${x.category})` : ""}
                  </option>
                ))}
              </select>
            </label>
          </div>

          {selectedExercise && (
            <div className="card soft coach-guide-box" style={{ marginTop: 12, padding: 12 }}>
              {resolveExerciseImage(selectedExercise.name, selectedExercise.imageUrl) && (
                <div
                  className="coach-guide-visual"
                  style={{ background: exercisePlateColor(selectedExercise.name) }}
                >
                  <img
                    src={resolveExerciseImage(selectedExercise.name, selectedExercise.imageUrl)}
                    alt={`Tư thế mẫu ${selectedExercise.name}`}
                    onError={(e) => {
                      const fb = exerciseLocalAsset(selectedExercise.name);
                      if (fb && e.currentTarget.src !== window.location.origin + fb) {
                        e.currentTarget.src = fb;
                      }
                    }}
                  />
                </div>
              )}
              <div style={{ flex: 1, minWidth: 200 }}>
                <div className="between" style={{ gap: 8 }}>
                  <strong className="small" style={{ color: "var(--text-strong)", fontWeight: 500 }}>
                    {parsedGuide?.metric || `Tư thế chuẩn · ${selectedExercise.name}`}
                  </strong>
                  {parsedGuide?.readyAngle != null && parsedGuide?.targetAngle != null && (
                    <span className="mono small muted">
                      {parsedGuide.movement === "isometric_hold"
                        ? `Giữ >= ${parsedGuide.targetAngle}°`
                        : `${parsedGuide.readyAngle}° ↔ ${parsedGuide.targetAngle}°`}
                    </span>
                  )}
                </div>
                {parsedGuide?.instruction && (
                  <p className="muted small" style={{ margin: "6px 0 0", lineHeight: 1.55 }}>
                    {parsedGuide.instruction}
                  </p>
                )}
              </div>
            </div>
          )}

          <div className="coach-camera" style={{ aspectRatio: ratio }}>
            <video
              ref={video}
              muted
              playsInline
              style={mode === "live" && facingMode === "user" ? { transform: "scaleX(-1)" } : undefined}
              aria-label="Khung hình tập luyện"
            />
            <canvas ref={canvas} aria-hidden="true" />

            {(mode === "clip" || mode === "live") && (
              <div className="coach-hud-overlay">
                <span className="coach-hud-pill">
                  <span className="status-dot ok" />
                  {mode === "clip" ? `Đang chấm video · ${clipProgress}% (${clipTimeLabel})` : "Camera trực tiếp"}
                </span>
                <span className="coach-hud-pill mono">
                  {isTimeBased
                    ? `Giữ ${liveHoldSeconds.toFixed(1)}s · ${liveHoldCalories.toFixed(1)} kcal`
                    : `Rep ${latest?.completedReps ?? 0} · Chuẩn ${latest?.formOkReps ?? 0}`}
                  {latest?.angleDegrees != null ? ` · ${latest.angleDegrees}°` : ""}
                </span>
              </div>
            )}

            {mode === "idle" && !hasVideoLoaded && <div className="coach-camera-empty">{idleMessage}</div>}
            {mode === "requesting_permission" && <div className="coach-camera-empty">Đang xin quyền truy cập camera…</div>}
            {mode === "starting" && <div className="coach-camera-empty">Đang mở camera và tải mô hình MoveNet…</div>}
          </div>

          {mode === "clip" && (
            <div style={{ marginTop: 12 }}>
              <div className="progress-bar">
                <span style={{ ["--value" as any]: `${clipProgress}%` }} />
              </div>
            </div>
          )}

          <div className="row coach-actions">
            {mode === "idle" && (
              <>
                <button className="btn compact-btn" disabled={!exerciseId || replayBusy} onClick={start}>
                  <Camera size={16} strokeWidth={1.5} /> {cameraIssue === "none" ? "Bắt đầu camera" : "Thử lại camera"}
                </button>
                <button
                  type="button"
                  className="btn ghost compact-btn"
                  disabled={replayBusy}
                  onClick={() => setFacingMode((prev) => (prev === "user" ? "environment" : "user"))}
                >
                  <RefreshCw size={15} strokeWidth={1.5} /> {facingMode === "user" ? "Camera trước" : "Camera sau"}
                </button>
              </>
            )}
            {(mode === "live" || mode === "stopped") && (
              <>
                <button className="btn compact-btn" onClick={() => end(true)}>
                  Kết thúc và lưu
                </button>
                <button className="btn ghost compact-btn" onClick={() => end(false)}>
                  Hủy phiên
                </button>
              </>
            )}
            {mode === "saving" && <span role="status" className="badge">Đang lưu kết quả…</span>}
            <button className="btn secondary compact-btn" disabled={mode !== "idle" || replayBusy} onClick={tryReplay}>
              <RotateCcw size={16} strokeWidth={1.5} /> {replayBusy ? "Đang chạy…" : "Thử dữ liệu mẫu"}
            </button>
          </div>

          <div className="card soft" style={{ marginTop: 16, padding: 16 }}>
            <div className="between" style={{ marginBottom: 8 }}>
              <strong className="row" style={{ gap: 8, color: "var(--text-strong)", fontWeight: 500 }}>
                <Film size={16} strokeWidth={1.5} className="muted" /> Phân tích video đã quay
              </strong>
              <span className="muted small">Tối đa 2 phút · xử lý tại trình duyệt</span>
            </div>
            <input
              type="file"
              accept="video/*"
              className="input"
              disabled={mode !== "idle"}
              onChange={(e) => handleSelectClip(e.target.files?.[0] ?? null)}
            />
            <div className="row coach-actions">
              <button
                className="btn compact-btn"
                disabled={!clip || !exerciseId || mode !== "idle" || replayBusy}
                onClick={analyzeClip}
              >
                <Play size={15} strokeWidth={1.5} /> {saved && hasVideoLoaded ? "Chấm lại video" : "Phân tích và lưu"}
              </button>
              {mode === "clip" && (
                <>
                  <span role="status" className="mono small muted">{clipProgress}%</span>
                  <button
                    type="button"
                    className="btn danger compact-btn"
                    onClick={() => {
                      const run = runRef.current;
                      if (run) stopCamera(run);
                    }}
                  >
                    <Square size={14} strokeWidth={1.5} /> Dừng
                  </button>
                </>
              )}
            </div>
          </div>

          {error && <p role="alert" className="coach-error">{error}</p>}
        </section>

        <section className="card stack">
          <div>
            <p className="page-eyebrow" style={{ marginBottom: 4 }}>Phản hồi tư thế</p>
            <h2 style={{ margin: 0, color: "var(--text-strong)", fontSize: 18, fontWeight: 500 }}>
              {poseLabel(latest?.phase)}
            </h2>
          </div>

          <div className="coach-metrics">
            {isTimeBased ? (
              <>
                <div>
                  <b className="mono">{liveHoldSeconds.toFixed(1)}s</b>
                  <span>Thời gian giữ</span>
                </div>
                <div>
                  <b className="mono" style={{ color: "var(--success)" }}>{liveGoodHoldSeconds.toFixed(1)}s</b>
                  <span>Giữ chuẩn trục</span>
                </div>
                <div>
                  <b className="mono" style={{ color: "#93c5fd" }}>{liveHoldCalories.toFixed(1)} kcal</b>
                  <span>Calo đã đốt</span>
                </div>
              </>
            ) : (
              <>
                <div>
                  <b className="mono">{latest?.completedReps ?? 0}</b>
                  <span>Tổng số rep</span>
                </div>
                <div>
                  <b className="mono" style={{ color: "var(--success)" }}>{latest?.formOkReps ?? 0}</b>
                  <span>Rep đạt chuẩn</span>
                </div>
                <div>
                  <b className="mono">{latest?.angleDegrees == null ? "—" : `${latest.angleDegrees}°`}</b>
                  <span>Góc khớp chính</span>
                </div>
              </>
            )}
          </div>

          {!isTimeBased && repAlerts.length > 0 && (
            <div className="card soft stack" style={{ padding: 14, gap: 8, borderColor: "rgba(229, 72, 77, 0.45)", background: "rgba(229, 72, 77, 0.08)" }}>
              <div className="between">
                <strong className="small" style={{ color: "#ffb4b6", fontWeight: 600 }}>
                  Cảnh báo chỉnh tư thế ({repAlerts.length} rep chưa chuẩn)
                </strong>
                <span className="mono small" style={{ color: "#fca5a5" }}>
                  Rep {repAlerts.map((a) => `#${a.repNumber}`).join(", ")}
                </span>
              </div>
              <div className="stack" style={{ gap: 6, maxHeight: 190, overflowY: "auto" }}>
                {[...repAlerts].reverse().map((alert) => (
                  <div
                    key={`${alert.repNumber}-${alert.issueCode}`}
                    style={{
                      display: "flex",
                      alignItems: "flex-start",
                      gap: 8,
                      padding: "7px 10px",
                      borderRadius: 6,
                      background: "rgba(6, 10, 20, 0.65)",
                      border: "1px solid rgba(229, 72, 77, 0.32)",
                      fontSize: 12.5,
                      lineHeight: 1.45
                    }}
                  >
                    <span
                      className="mono"
                      style={{
                        padding: "2px 6px",
                        borderRadius: 4,
                        background: "rgba(229, 72, 77, 0.22)",
                        color: "#ff9ea1",
                        fontWeight: 600,
                        fontSize: 11.5,
                        flexShrink: 0
                      }}
                    >
                      Rep #{alert.repNumber}
                    </span>
                    <span style={{ color: "var(--text)" }}>
                      {alert.message.replace(/^Rep #\d+ chưa chuẩn:\s*/i, "")}
                    </span>
                  </div>
                ))}
              </div>
            </div>
          )}

          {!isTimeBased && (latest?.completedReps ?? 0) > 0 && repAlerts.length === 0 && (
            <div className="notice" style={{ borderColor: "rgba(76, 195, 138, 0.4)", color: "#a7f3d0" }}>
              Toàn bộ {latest?.completedReps} rep đã thực hiện đều đạt chuẩn biên độ và trục thân!
            </div>
          )}

          {isTimeBased && (
            <div className="notice" style={{ borderColor: "rgba(59, 130, 246, 0.35)" }}>
              Bài tập giữ tư thế theo thời gian (không đếm reps). Calo được tính trực tiếp từ số giây giữ ({selectedExercise?.caloriesPerMinute || 4} kcal/phút).
            </div>
          )}

          <div className="card soft" style={{ padding: 16 }}>
            <div className="between" style={{ marginBottom: 10 }}>
              <strong className="small" style={{ color: "var(--text-strong)", fontWeight: 500 }}>
                Thông số góc khớp (Trái / Phải)
              </strong>
              <span className="mono small muted">2D Pose</span>
            </div>
            <div className="joint-angles-grid">
              <div className={`joint-angle-item ${primaryJointKey === "elbow" ? "highlight" : ""}`}>
                <span className="muted small">Khuỷu tay</span>
                <strong>{pickSideAngle(jointAngles.elbowLeft, jointAngles.elbowRight)}</strong>
              </div>
              <div className={`joint-angle-item ${primaryJointKey === "shoulder" ? "highlight" : ""}`}>
                <span className="muted small">Khớp vai</span>
                <strong>{pickSideAngle(jointAngles.shoulderLeft, jointAngles.shoulderRight)}</strong>
              </div>
              <div className={`joint-angle-item ${primaryJointKey === "hip" ? "highlight" : ""}`}>
                <span className="muted small">Khớp hông</span>
                <strong>{pickSideAngle(jointAngles.hipLeft, jointAngles.hipRight)}</strong>
              </div>
              <div className={`joint-angle-item ${primaryJointKey === "knee" ? "highlight" : ""}`}>
                <span className="muted small">Đầu gối</span>
                <strong>{pickSideAngle(jointAngles.kneeLeft, jointAngles.kneeRight)}</strong>
              </div>
            </div>
          </div>

          {hint && <div className="notice">{hint}</div>}

          {saved && (
            <div className="coach-result">
              <strong style={{ color: "var(--success)", fontWeight: 500 }}>
                {saved.result.trackingMode === "time"
                  ? `Đã lưu phiên giữ tư thế (${saved.durationSeconds.toFixed(1)}s · ${(saved.caloriesBurned ?? liveHoldCalories).toFixed(1)} kcal)`
                  : `Đã lưu phiên tập (${saved.result.completedReps} rep · ${saved.result.formOkReps} chuẩn · ${Math.round(saved.durationSeconds)}s)`}
              </strong>
              {saved.feedbackSummary && (
                <p className="muted small" style={{ margin: "6px 0 0", lineHeight: 1.5 }}>
                  {saved.feedbackSummary}
                </p>
              )}
              <div className="row coach-actions">
                <Link className="btn secondary compact-btn" href="/progress">
                  Xem tiến độ
                </Link>
                <Link className="btn ghost compact-btn" href={`/community?analysisId=${saved.analysisId}`}>
                  <Upload size={15} strokeWidth={1.5} /> Chia sẻ lên Cộng đồng
                </Link>
              </div>
            </div>
          )}

          {replay && (
            <div className="coach-result">
              <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>
                Ca mẫu Squat: {replay.summary.completedReps} rep
              </strong>
              <p className="small muted" style={{ margin: "4px 0 0" }}>
                Đã đối chiếu {replay.trackedFrames} mẫu điểm khớp, ca thử không ghi vào lịch sử
              </p>
            </div>
          )}

          <p className="small muted" style={{ margin: 0 }}>
            Góc khớp tính trực tiếp từ tọa độ Vai, Khuỷu, Cổ tay, Hông, Gối và Cổ chân trên mặt phẳng ảnh 2D.
          </p>
        </section>
      </div>
    </div>
  );
}
