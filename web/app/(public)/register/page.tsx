"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { FormEvent, useState } from "react";
import { useAuth } from "@/app/components/AuthProvider";

export default function RegisterPage() {
  const router = useRouter();
  const { register } = useAuth();
  const [form, setForm] = useState({ username: "", fullName: "", email: "", password: "" });
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError("");
    setMessage("");
    setLoading(true);
    try {
      await register(form);
      setMessage("Tạo tài khoản thành công, đang chuyển sang trang đăng nhập…");
      setTimeout(() => router.push("/login"), 700);
    } catch (err: any) {
      setError(err?.message || "Đăng ký không thành công");
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="auth-shell">
      <form className="card auth-card stack" onSubmit={handleSubmit}>
        <div>
          <h1 className="card-title" style={{ fontSize: 20, marginBottom: 4 }}>Tạo tài khoản</h1>
          <p className="muted small" style={{ margin: 0 }}>Lưu hồ sơ TDEE, kết quả chấm góc khớp và nhật ký bữa ăn</p>
        </div>
        {message && <div className="notice">{message}</div>}
        {error && <div className="notice error">{error}</div>}
        <label className="label">
          Tên đăng nhập
          <input
            className="input"
            value={form.username}
            onChange={(e) => setForm({ ...form, username: e.target.value })}
            required
          />
        </label>
        <label className="label">
          Họ và tên
          <input
            className="input"
            value={form.fullName}
            onChange={(e) => setForm({ ...form, fullName: e.target.value })}
          />
        </label>
        <label className="label">
          Email
          <input
            className="input"
            type="email"
            value={form.email}
            onChange={(e) => setForm({ ...form, email: e.target.value })}
          />
        </label>
        <label className="label">
          Mật khẩu
          <input
            className="input"
            type="password"
            value={form.password}
            onChange={(e) => setForm({ ...form, password: e.target.value })}
            required
            minLength={6}
          />
        </label>
        <button className="btn full" disabled={loading}>
          {loading ? "Đang tạo…" : "Tạo tài khoản"}
        </button>
        <p className="muted small" style={{ margin: 0 }}>
          Đã có tài khoản?{" "}
          <Link href="/login" style={{ color: "var(--text-strong)", fontWeight: 500 }}>
            Đăng nhập
          </Link>
        </p>
      </form>
    </main>
  );
}
