"use client";

import { ChangeEvent, FormEvent, useEffect, useMemo, useRef, useState } from "react";
import { Camera, Save, Trash2, Upload, User } from "lucide-react";
import { api, getStoredSession, toAssetUrl } from "@/services/api";

const genderOptions = [
  { value: 0, label: "Nam" },
  { value: 1, label: "Nữ" },
  { value: 2, label: "Khác" }
];
const activityOptions = [
  { value: 0, label: "Ít vận động", factor: "1.2" },
  { value: 1, label: "Vận động nhẹ (1–3 buổi/tuần)", factor: "1.375" },
  { value: 2, label: "Vận động vừa (3–5 buổi/tuần)", factor: "1.55" },
  { value: 3, label: "Vận động nhiều (6–7 buổi/tuần)", factor: "1.725" },
  { value: 4, label: "Cường độ cao", factor: "1.9" }
];
const goalOptions = [
  { value: 0, label: "Giảm mỡ", note: "TDEE − 500 kcal/ngày" },
  { value: 1, label: "Duy trì vóc dáng", note: "Giữ theo TDEE vận động" },
  { value: 2, label: "Tăng cơ", note: "TDEE + 300 kcal/ngày" }
];

function enumToNumber(value: string | number | undefined, values: string[]): number {
  if (typeof value === "number") return value;
  const index = values.findIndex((x) => x.toLowerCase() === String(value || "").toLowerCase());
  return index >= 0 ? index : 0;
}

function bmiStatus(bmi: number) {
  if (!bmi) return "Chưa có dữ liệu đo";
  if (bmi < 18.5) return "Thiếu cân (< 18.5)";
  if (bmi < 23) return "Cân đối chuẩn châu Á (18.5 – 22.9)";
  if (bmi < 25) return "Thừa cân nhẹ (23 – 24.9)";
  if (bmi < 30) return "Thừa cân (25 – 29.9)";
  return "Béo phì (>= 30)";
}

export default function ProfilePage() {
  const [form, setForm] = useState({ height: 170, weight: 65, age: 22, gender: 0, activityLevel: 2, goal: 1 });
  const [metrics, setMetrics] = useState({ bmi: 0, bmr: 0, tdee: 0 });
  const [avatarUrl, setAvatarUrl] = useState<string | null>(null);
  const [avatarVersion, setAvatarVersion] = useState(0);
  const [uploadingAvatar, setUploadingAvatar] = useState(false);
  const [username, setUsername] = useState("");
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    const session = getStoredSession();
    if (session?.username) setUsername(session.username);

    api.profile
      .get()
      .then((p) => {
        setForm({
          height: p.height,
          weight: p.weight,
          age: p.age,
          gender: enumToNumber(p.gender, ["Male", "Female", "Other"]),
          activityLevel: enumToNumber(p.activityLevel, ["Sedentary", "LightlyActive", "ModeratelyActive", "VeryActive", "ExtraActive"]),
          goal: enumToNumber(p.goal, ["WeightLoss", "Maintenance", "MuscleGain"])
        });
        setMetrics({ bmi: p.bmi, bmr: p.bmr, tdee: p.tdee });
        setAvatarUrl(p.avatarUrl || null);
      })
      .catch(() =>
        setError("Chưa có hồ sơ sức khỏe, hãy nhập chỉ số cơ thể để hệ thống tính BMI, BMR và TDEE")
      );
  }, []);

  const avatarSrc = useMemo(() => {
    if (!avatarUrl) return "";
    const resolved = toAssetUrl(avatarUrl);
    return avatarVersion > 0 ? `${resolved}${resolved.includes("?") ? "&" : "?"}v=${avatarVersion}` : resolved;
  }, [avatarUrl, avatarVersion]);

  async function handleAvatarChange(e: ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    e.target.value = "";
    if (!file) return;
    if (file.size > 10 * 1024 * 1024) {
      setError("Ảnh đại diện vượt quá giới hạn 10MB");
      return;
    }

    setError("");
    setMessage("");
    setUploadingAvatar(true);
    try {
      const fd = new FormData();
      fd.append("image", file);
      const res = await api.profile.uploadAvatar(fd);
      setAvatarUrl(res.avatarUrl || res.profile?.avatarUrl || null);
      setAvatarVersion((v) => v + 1);
      if (res.profile) {
        setMetrics({ bmi: res.profile.bmi, bmr: res.profile.bmr, tdee: res.profile.tdee });
      }
      setMessage("Đã cập nhật ảnh bản thân trong hồ sơ sức khỏe");
    } catch (err: any) {
      setError(err?.message || "Không tải được ảnh đại diện");
    } finally {
      setUploadingAvatar(false);
    }
  }

  async function handleRemoveAvatar() {
    setError("");
    setMessage("");
    setUploadingAvatar(true);
    try {
      await api.profile.removeAvatar();
      setAvatarUrl(null);
      setMessage("Đã gỡ ảnh đại diện hồ sơ");
    } catch (err: any) {
      setError(err?.message || "Không gỡ được ảnh đại diện");
    } finally {
      setUploadingAvatar(false);
    }
  }

  const selectedActivity = useMemo(
    () => activityOptions.find((x) => x.value === form.activityLevel) || activityOptions[0],
    [form.activityLevel]
  );
  const selectedGoal = useMemo(
    () => goalOptions.find((x) => x.value === form.goal) || goalOptions[1],
    [form.goal]
  );

  async function save(e: FormEvent) {
    e.preventDefault();
    setError("");
    setMessage("");
    try {
      const res = await api.profile.upsert(form);
      setMetrics({ bmi: res.profile.bmi, bmr: res.profile.bmr, tdee: res.profile.tdee });
      setMessage("Đã cập nhật hồ sơ sức khỏe");
    } catch (err: any) {
      setError(err?.message || "Không lưu được hồ sơ");
    }
  }

  return (
    <section className="page stack" style={{ gap: 24 }}>
      <div>
        <p className="page-eyebrow">Chỉ số sinh trắc</p>
        <h1 className="page-title">Hồ sơ sức khỏe</h1>
        <p className="page-subtitle">Dữ liệu chiều cao, cân nặng và tần suất vận động dùng để tính mục tiêu calories và macro mỗi ngày</p>
      </div>

      {message && <div className="notice">{message}</div>}
      {error && <div className="notice warn">{error}</div>}

      <div className="card profile-avatar-card">
        <div className="profile-avatar-preview">
          {avatarSrc ? (
            <img src={avatarSrc} alt={username ? `Ảnh của ${username}` : "Ảnh hồ sơ sức khỏe"} />
          ) : (
            <div className="profile-avatar-placeholder">
              {username ? <span>{username.slice(0, 2).toUpperCase()}</span> : <User size={30} strokeWidth={1.5} />}
            </div>
          )}
          <span className="profile-avatar-badge" aria-hidden="true">
            <Camera size={14} strokeWidth={1.75} />
          </span>
        </div>

        <div className="profile-avatar-info">
          <div className="row" style={{ gap: 8, alignItems: "center" }}>
            <h2 className="card-title" style={{ margin: 0 }}>
              Ảnh bản thân &amp; theo dõi vóc dáng
            </h2>
            {username && <span className="pill">{username}</span>}
          </div>
          <p className="metric-note" style={{ marginTop: 4 }}>
            Cập nhật ảnh chân dung hoặc ảnh hình thể hiện tại để đồng bộ hiển thị ở mục <strong>Tiến độ</strong> trên cả Web và App Android, giúp bạn thấy rõ hành trình thay đổi của chính mình.
          </p>
          <div className="row" style={{ marginTop: 12, gap: 10 }}>
            <input
              ref={fileInputRef}
              type="file"
              accept="image/jpeg,image/png,image/webp,image/gif"
              style={{ display: "none" }}
              onChange={handleAvatarChange}
            />
            <button
              type="button"
              className="btn"
              disabled={uploadingAvatar}
              onClick={() => fileInputRef.current?.click()}
            >
              <Upload size={15} strokeWidth={1.6} />
              {uploadingAvatar ? "Đang tải ảnh..." : avatarSrc ? "Đổi ảnh bản thân" : "Tải ảnh bản thân"}
            </button>
            {avatarSrc && (
              <button
                type="button"
                className="btn secondary"
                disabled={uploadingAvatar}
                onClick={handleRemoveAvatar}
              >
                <Trash2 size={15} strokeWidth={1.6} /> Gỡ ảnh
              </button>
            )}
          </div>
        </div>
      </div>

      <div className="grid">
        <form className="card col-7 stack" onSubmit={save}>
          <h2 className="card-title" style={{ margin: 0 }}>Thông số cơ thể</h2>
          <div className="form-grid">
            <label className="label">
              Chiều cao (cm)
              <input
                className="input mono"
                type="number"
                min={50}
                max={250}
                value={form.height}
                onChange={(e) => setForm({ ...form, height: Number(e.target.value) })}
              />
            </label>
            <label className="label">
              Cân nặng (kg)
              <input
                className="input mono"
                type="number"
                min={30}
                max={300}
                value={form.weight}
                onChange={(e) => setForm({ ...form, weight: Number(e.target.value) })}
              />
            </label>
            <label className="label">
              Tuổi
              <input
                className="input mono"
                type="number"
                min={10}
                max={100}
                value={form.age}
                onChange={(e) => setForm({ ...form, age: Number(e.target.value) })}
              />
            </label>
            <label className="label">
              Giới tính
              <select
                className="select"
                value={form.gender}
                onChange={(e) => setForm({ ...form, gender: Number(e.target.value) })}
              >
                {genderOptions.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </label>
            <label className="label">
              Mức vận động
              <select
                className="select"
                value={form.activityLevel}
                onChange={(e) => setForm({ ...form, activityLevel: Number(e.target.value) })}
              >
                {activityOptions.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </label>
            <label className="label">
              Mục tiêu thể hình
              <select
                className="select"
                value={form.goal}
                onChange={(e) => setForm({ ...form, goal: Number(e.target.value) })}
              >
                {goalOptions.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </label>
          </div>

          <div className="health-formula">
            <strong style={{ color: "var(--text-strong)", fontSize: 13, fontWeight: 500 }}>
              Công thức Mifflin-St Jeor đang áp dụng
            </strong>
            <p className="metric-note">
              BMI = kg / m². BMR = 10×kg + 6.25×cm − 5×tuổi (+5 với Nam, −161 với Nữ). TDEE = BMR ×{" "}
              <span className="mono">{selectedActivity.factor}</span>, điều chỉnh theo mục tiêu:{" "}
              <span className="mono">{selectedGoal.note}</span>.
            </p>
          </div>

          <div>
            <button className="btn" type="submit">
              <Save size={16} strokeWidth={1.5} /> Lưu hồ sơ
            </button>
          </div>
        </form>

        <div className="col-5 stack">
          <div className="card kpi">
            <span className="kpi-label">Chỉ số khối cơ thể (BMI)</span>
            <strong>{Number(metrics.bmi || 0).toFixed(1)}</strong>
            <p className="metric-note">{bmiStatus(Number(metrics.bmi || 0))}</p>
          </div>
          <div className="card kpi">
            <span className="kpi-label">Chuyển hóa cơ bản (BMR)</span>
            <strong>{Math.round(metrics.bmr || 0)} kcal</strong>
            <p className="metric-note">Năng lượng nền duy trì cơ thể ở trạng thái nghỉ</p>
          </div>
          <div className="card kpi">
            <span className="kpi-label">Mục tiêu nạp mỗi ngày (TDEE)</span>
            <strong style={{ color: "var(--brand)" }}>{Math.round(metrics.tdee || 0)} kcal</strong>
            <p className="metric-note">Mốc chuẩn đồng bộ trực tiếp sang trang Dinh dưỡng</p>
          </div>
        </div>
      </div>
    </section>
  );
}
