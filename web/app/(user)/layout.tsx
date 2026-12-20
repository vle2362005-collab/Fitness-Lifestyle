"use client";

import { RequireAuth } from "@/app/components/AuthProvider";

export default function UserLayout({ children }: { children: React.ReactNode }) {
  return (
    <RequireAuth>
      <div className="user-shell">
        <main className="main-content">{children}</main>
      </div>
    </RequireAuth>
  );
}
