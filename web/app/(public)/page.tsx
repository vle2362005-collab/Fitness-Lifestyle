import Link from "next/link";
import { Activity, ArrowRight, Camera, Users, Utensils } from "lucide-react";

const capabilities = [
  {
    icon: <Camera size={18} strokeWidth={1.5} />,
    title: "Đo góc khớp 2D cho 15 bài tập",
    text: "MoveNet trích xuất tọa độ khớp tại trình duyệt, máy chủ tính góc khuỷu, vai, hông, gối và chỉ cộng rep khi đạt đủ biên độ."
  },
  {
    icon: <Utensils size={18} strokeWidth={1.5} />,
    title: "Cân đối khẩu phần theo TDEE",
    text: "Tự động tính BMI, BMR, TDEE từ hồ sơ sức khỏe và phân bổ lượng calories, protein, carbs, fat cho từng bữa sáng, trưa, tối, phụ."
  },
  {
    icon: <Activity size={18} strokeWidth={1.5} />,
    title: "Theo dõi độ ổn định tư thế",
    text: "Tổng hợp lịch sử tập luyện theo chu kỳ 14 ngày để bạn biết tỷ lệ rep chuẩn form đang cải thiện hay cần điều chỉnh biên độ."
  },
  {
    icon: <Users size={18} strokeWidth={1.5} />,
    title: "Chia sẻ buổi tập & góp ý kỹ thuật",
    text: "Đính kèm tóm tắt số rep, thời lượng và ảnh buổi tập lên bảng tin để cộng đồng trao đổi kinh nghiệm sửa tư thế."
  }
];

export default function HomePage() {
  return (
    <main>
      <section className="hero">
        <div className="container hero-shell">
          <div className="hero-copy">
            <h1>Đo góc khớp qua camera, đếm đúng từng rep tập tại nhà</h1>
            <p>
              Kiểm soát biên độ tư thế cho 15 bài tập cơ bản bằng hình chiếu khớp 2D, đồng bộ nhật ký tập luyện và khẩu phần ăn theo mục tiêu TDEE trên cả Web và Android.
            </p>
            <div className="hero-actions">
              <Link href="/login" className="btn hero-cta">
                Bắt đầu tập luyện <ArrowRight size={16} strokeWidth={1.5} />
              </Link>
              <Link href="/register" className="btn secondary hero-cta">
                Tạo tài khoản
              </Link>
            </div>
          </div>

          {/* Coded Product Moment: Khung đo góc khớp 2D thực tế của AI Coach */}
          <div className="pose-preview-window" aria-label="Mô phỏng màn hình đo góc khớp AI Coach">
            <div className="pose-preview-topbar">
              <span className="row" style={{ gap: 8 }}>
                <span className="status-dot ok" />
                <span style={{ color: "var(--text-strong)", fontWeight: 500 }}>AI Coach · Squat</span>
              </span>
              <span className="mono">Góc quay ngang · 2D Pose</span>
            </div>

            <div className="pose-preview-stage">
              <div className="pose-svg-frame">
                <svg viewBox="0 0 320 248" width="100%" height="248" fill="none" aria-hidden="true">
                  {/* Lưới tọa độ kỹ thuật mảnh */}
                  <line x1="20" y1="56" x2="300" y2="56" stroke="rgba(238,240,245,0.05)" strokeWidth="1" />
                  <line x1="20" y1="124" x2="300" y2="124" stroke="rgba(238,240,245,0.05)" strokeWidth="1" />
                  <line x1="20" y1="192" x2="300" y2="192" stroke="rgba(238,240,245,0.08)" strokeWidth="1" />
                  <line x1="160" y1="20" x2="160" y2="216" stroke="rgba(238,240,245,0.05)" strokeDasharray="3 3" strokeWidth="1" />

                  {/* Trục gióng thẳng đứng tại khớp hông */}
                  <line x1="118" y1="54" x2="118" y2="152" stroke="rgba(238,240,245,0.18)" strokeDasharray="3 3" strokeWidth="1" />

                  {/* Cung quạt đo góc khớp gối (98° <= 105° đạt chuẩn) */}
                  <path d="M 196 146 L 170 143 A 26 26 0 0 0 183 168 Z" fill="rgba(76, 195, 138, 0.22)" />
                  <path d="M 170 143 A 26 26 0 0 0 183 168" stroke="#4cc38a" strokeWidth="1.8" />

                  {/* Cung quạt đo góc khớp hông (94°) */}
                  <path d="M 118 140 L 128 119 A 22 22 0 0 1 140 142 Z" fill="rgba(59, 130, 246, 0.18)" />
                  <path d="M 128 119 A 22 22 0 0 1 140 142" stroke="#3b82f6" strokeWidth="1.6" />

                  {/* Các đoạn xương: Vai -> Khuỷu -> Cổ tay, Vai -> Hông -> Gối -> Cổ chân */}
                  <polyline
                    points="192,84 226,98 250,90"
                    stroke="#3b82f6"
                    strokeWidth="2.6"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                  <polyline
                    points="154,68 118,140 196,146 174,206"
                    stroke="#3b82f6"
                    strokeWidth="3"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                  <line x1="154" y1="68" x2="192" y2="84" stroke="#3b82f6" strokeWidth="2.6" strokeLinecap="round" />

                  {/* Các điểm khớp (Keypoints) */}
                  {[
                    [158, 44],
                    [154, 68],
                    [192, 84],
                    [226, 98],
                    [250, 90],
                    [118, 140],
                    [196, 146],
                    [174, 206]
                  ].map(([cx, cy], idx) => (
                    <g key={idx}>
                      <circle cx={cx} cy={cy} r="5" fill="#0b0d14" stroke="#eef0f5" strokeWidth="1.8" />
                    </g>
                  ))}

                  {/* Nhãn đo góc khớp trực tiếp trên khung */}
                  <g transform="translate(206, 132)">
                    <rect width="68" height="22" rx="5" fill="#07080d" stroke="rgba(76,195,138,0.45)" />
                    <text x="34" y="14.5" textAnchor="middle" fill="#86efac" fontSize="11" fontFamily="JetBrains Mono, monospace">
                      Gối 98°
                    </text>
                  </g>
                  <g transform="translate(36, 128)">
                    <rect width="72" height="22" rx="5" fill="#07080d" stroke="rgba(59,130,246,0.4)" />
                    <text x="36" y="14.5" textAnchor="middle" fill="#93c5fd" fontSize="11" fontFamily="JetBrains Mono, monospace">
                      Hông 94°
                    </text>
                  </g>
                  <g transform="translate(64, 58)">
                    <rect width="76" height="22" rx="5" fill="#07080d" stroke="rgba(238,240,245,0.16)" />
                    <text x="38" y="14.5" textAnchor="middle" fill="#a3a9b8" fontSize="11" fontFamily="JetBrains Mono, monospace">
                      Lưng 22°
                    </text>
                  </g>
                </svg>
              </div>

              <div className="pose-telemetry-col">
                <div className="pose-telemetry-box">
                  <span className="small muted">Trạng thái chu kỳ</span>
                  <strong style={{ color: "var(--text-strong)", fontSize: 15, fontWeight: 500 }}>
                    Đã đạt ngưỡng biên độ
                  </strong>
                  <span className="small" style={{ color: "var(--success)" }}>
                    Gối &le; 105° · Trục lưng ổn định
                  </span>
                </div>

                <div className="pose-telemetry-box">
                  <div className="pose-telemetry-row">
                    <span className="muted">Rep hoàn tất</span>
                    <strong className="mono" style={{ color: "var(--text-strong)" }}>12 / 12</strong>
                  </div>
                  <div className="pose-telemetry-row">
                    <span className="muted">Tỷ lệ đạt luật</span>
                    <strong className="mono" style={{ color: "var(--success)" }}>92%</strong>
                  </div>
                  <div className="pose-telemetry-row">
                    <span className="muted">Góc gối mục tiêu</span>
                    <strong className="mono" style={{ color: "var(--text)" }}>155° ↔ 105°</strong>
                  </div>
                  <div className="pose-telemetry-row">
                    <span className="muted">Năng lượng ngày</span>
                    <strong className="mono" style={{ color: "var(--text)" }}>1.840 / 2.140 kcal</strong>
                  </div>
                </div>
              </div>
            </div>

            <div className="pose-preview-footer">
              <span className="muted">15 bài tập theo 6 nhóm cơ có cấu hình góc khớp riêng</span>
              <span className="mono" style={{ color: "var(--text)" }}>engine · coach-csharp-03</span>
            </div>
          </div>
        </div>
      </section>

      <section className="landing-section">
        <div className="container stack" style={{ gap: 24 }}>
          <div>
            <h2 className="page-title" style={{ fontSize: 24 }}>Cấu trúc cốt lõi của hệ thống</h2>
            <p className="page-subtitle">Tập trung vào đo lường tư thế thực tế, theo dõi lịch sử tập và kiểm soát dinh dưỡng hằng ngày.</p>
          </div>
          <div className="grid">
            {capabilities.map((item) => (
              <div className="card col-3 feature-card" key={item.title}>
                <span className="muted">{item.icon}</span>
                <h3>{item.title}</h3>
                <p>{item.text}</p>
              </div>
            ))}
          </div>
        </div>
      </section>
    </main>
  );
}
