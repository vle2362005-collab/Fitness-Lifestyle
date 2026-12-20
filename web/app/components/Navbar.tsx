"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { LogOut } from "lucide-react";
import { useAuth } from "./AuthProvider";

const userLinks = [
  { href: "/dashboard", label: "Tổng quan" },
  { href: "/exercises", label: "Bài tập" },
  { href: "/trueformcoach", label: "AI Coach" },
  { href: "/nutrition", label: "Dinh dưỡng" },
  { href: "/progress", label: "Tiến độ" },
  { href: "/community", label: "Cộng đồng" },
  { href: "/profile", label: "Hồ sơ" }
];

export default function Navbar() {
  const pathname = usePathname();
  const { user, isAdmin, logout } = useAuth();

  return (
    <header className="navbar">
      <div className="container navbar-inner">
        <Link href={user ? "/dashboard" : "/"} className="logo" aria-label="Trang chủ FitnessLifestyle">
          <span className="logo-glyph" aria-hidden="true">
            <svg width="14" height="14" viewBox="0 0 16 16" fill="none">
              <path d="M3 13L7.5 4L13 13" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" />
              <path d="M5.4 9.5C6.8 8.3 8.9 8.3 10.4 9.5" stroke="#4cc38a" strokeWidth="1.4" strokeLinecap="round" />
            </svg>
          </span>
          <span>FitnessLifestyle</span>
        </Link>

        <nav className="nav-links">
          {user ? (
            <>
              {userLinks.map((link) => (
                <Link
                  key={link.href}
                  href={link.href}
                  className={`nav-link ${pathname.startsWith(link.href) ? "active" : ""}`}
                >
                  {link.label}
                </Link>
              ))}
              {isAdmin && (
                <Link href="/admin" className={`nav-link ${pathname.startsWith("/admin") ? "active" : ""}`}>
                  Quản trị
                </Link>
              )}
              <button className="btn ghost compact-btn" style={{ marginLeft: 4 }} onClick={logout}>
                <LogOut size={16} strokeWidth={1.5} /> Đăng xuất
              </button>
            </>
          ) : (
            <>
              <Link href="/login" className="nav-text-link">
                Đăng nhập
              </Link>
              <Link href="/register" className="btn compact-btn">
                Tạo tài khoản
              </Link>
            </>
          )}
        </nav>
      </div>
    </header>
  );
}
