"use client";

import { useEffect, useState } from "react";
import { RefreshCw } from "lucide-react";
import { api } from "@/services/api";
import type { AdminStats } from "@/lib/types";

export default function AdminPage() {
  const [stats, setStats] = useState<AdminStats | null>(null);
  const [error, setError] = useState("");

  async function load() {
    setError("");
    try {
      setStats(await api.admin.stats());
    } catch (err: any) {
      setError(err?.message || "Không tải được số liệu quản trị");
    }
  }

  useEffect(() => {
    load();
  }, []);

  const cards = [
    { label: "Người dùng đăng ký", value: stats?.totalUsers || 0 },
    { label: "Bài tập trong thư viện", value: stats?.totalExercises || 0 },
    { label: "Phiên tập đã lưu", value: stats?.totalWorkoutSessions || 0 },
    { label: "Phiên chấm AI Coach", value: stats?.totalAnalyses || 0 },
    { label: "Nhật ký bữa ăn", value: stats?.totalNutritionLogs || 0 },
    { label: "Tổng calories tiêu hao", value: `${Math.round(stats?.totalCaloriesBurned || 0)} kcal` }
  ];

  return (
    <section className="page stack" style={{ paddingTop: 8, gap: 24 }}>
      <div className="between">
        <div>
          <p className="page-eyebrow">Quản trị</p>
          <h1 className="page-title">Tổng quan hệ thống</h1>
          <p className="page-subtitle">Theo dõi số lượng tài khoản, danh mục bài tập, phiên chấm tư thế và nhật ký dinh dưỡng</p>
        </div>
        <button className="btn secondary" onClick={load}>
          <RefreshCw size={16} strokeWidth={1.5} /> Làm mới
        </button>
      </div>

      {error && <div className="notice error">{error}</div>}

      <div className="grid">
        {cards.map((c) => (
          <div className="card col-4 kpi" key={c.label}>
            <span className="kpi-label">{c.label}</span>
            <strong>{c.value}</strong>
          </div>
        ))}
      </div>
    </section>
  );
}
