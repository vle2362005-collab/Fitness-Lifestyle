"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { BarChart3, Dumbbell, Utensils, Users } from "lucide-react";
import { RequireAdmin } from "@/app/components/AuthProvider";

const links = [
  { href: "/admin", label: "Tổng quan", icon: BarChart3 },
  { href: "/admin/exercises", label: "Bài tập", icon: Dumbbell },
  { href: "/admin/foods", label: "Món ăn", icon: Utensils },
  { href: "/admin/users", label: "Người dùng", icon: Users }
];

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  return (
    <RequireAdmin>
      <div className="sidebar-layout">
        <aside className="sidebar">
          <div style={{ padding: "4px 8px 12px", borderBottom: "1px solid var(--line)", marginBottom: 12 }}>
            <strong style={{ color: "var(--text-strong)", fontWeight: 500, fontSize: 14 }}>Quản trị hệ thống</strong>
            <div className="muted small" style={{ marginTop: 2 }}>Bài tập · Thực phẩm · Tài khoản</div>
          </div>
          <nav className="sidebar-links">
            {links.map((link) => {
              const Icon = link.icon;
              const active = link.href === "/admin" ? pathname === "/admin" : pathname.startsWith(link.href);
              return (
                <Link key={link.href} href={link.href} className={`sidebar-link ${active ? "active" : ""}`}>
                  <Icon size={16} strokeWidth={1.5} className="muted" />
                  <span>{link.label}</span>
                </Link>
              );
            })}
          </nav>
        </aside>
        <main className="main-content">{children}</main>
      </div>
    </RequireAdmin>
  );
}
