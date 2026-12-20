"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { FormEvent, useState } from "react";
import { useAuth } from "@/app/components/AuthProvider";
import { isAdminRole } from "@/services/api";

export default function LoginPage() {
  const router = useRouter();
  const { login } = useAuth();
  const [usernameOrEmail, setUsernameOrEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError("");
    setLoading(true);
    try {
      const session = await login(usernameOrEmail, password);
      router.push(isAdminRole(session.role) ? "/admin" : "/dashboard");
    } catch (err: any) {
      setError(err?.message || "Đăng nhập không thành công, vui lòng kiểm tra lại tài khoản");
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="auth-shell">
      <form className="card auth-card stack" onSubmit={handleSubmit}>
        <div>
          <h1 className="card-title" style={{ fontSize: 20, marginBottom: 4 }}>Đăng nhập</h1>
          <p className="muted small" style={{ margin: 0 }}>Truy cập lịch sử tập luyện, AI Coach và nhật ký dinh dưỡng</p>
        </div>
        {error && <div className="notice error">{error}</div>}
        <label className="label">
          Tên đăng nhập hoặc email
          <input
            className="input"
            value={usernameOrEmail}
            onChange={(e) => setUsernameOrEmail(e.target.value)}
            placeholder="username hoặc email"
            required
          />
        </label>
        <label className="label">
          Mật khẩu
          <input
            className="input"
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder="Nhập mật khẩu"
            required
          />
        </label>
        <button className="btn full" disabled={loading}>
          {loading ? "Đang đăng nhập…" : "Đăng nhập"}
        </button>
        <p className="muted small" style={{ margin: 0 }}>
          Chưa có tài khoản?{" "}
          <Link href="/register" style={{ color: "var(--text-strong)", fontWeight: 500 }}>
            Tạo tài khoản
          </Link>
        </p>
      </form>
    </main>
  );
}
