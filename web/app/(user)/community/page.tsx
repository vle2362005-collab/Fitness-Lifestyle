"use client";

import { useEffect, useRef, useState } from "react";
import { Dumbbell, Heart, ImagePlus, MessageCircle, Pencil, RefreshCw, Send, Trash2, X } from "lucide-react";
import { api, toAssetUrl } from "@/services/api";
import { communityApi } from "@/lib/dacn";
import type { Comment, FeedPost } from "@/lib/dacn";
import type { WorkoutAnalysis } from "@/lib/types";

const message = (error: unknown) => (error instanceof Error ? error.message : "Không thực hiện được thao tác.");

function dateLabel(value: string) {
  const input = /(?:Z|[+-]\d\d:\d\d)$/.test(value) ? value : value + "Z";
  const date = new Date(input);
  return Number.isFinite(date.getTime()) ? date.toLocaleString("vi-VN") : "";
}

function avatarLetter(name?: string | null) {
  const clean = (name || "U").trim();
  return (clean[0] || "U").toUpperCase();
}

export default function CommunityPage() {
  const [posts, setPosts] = useState<FeedPost[]>([]);
  const [before, setBefore] = useState<number | null>(null);
  const [history, setHistory] = useState<WorkoutAnalysis[]>([]);
  const [selected, setSelected] = useState<number | null>(null);
  const [content, setContent] = useState("");
  const [imageFile, setImageFile] = useState<File | null>(null);
  const [imagePreview, setImagePreview] = useState<string>("");
  const [existingImageUrl, setExistingImageUrl] = useState<string | null>(null);
  const [removeExistingImage, setRemoveExistingImage] = useState(false);
  const [lightboxUrl, setLightboxUrl] = useState<string | null>(null);

  const [editing, setEditing] = useState<number | null>(null);
  const [busy, setBusy] = useState(true);
  const [loadingMore, setLoadingMore] = useState(false);
  const [error, setError] = useState("");
  const [open, setOpen] = useState<number | null>(null);
  const [comments, setComments] = useState<Comment[]>([]);
  const [commentBefore, setCommentBefore] = useState<number | null>(null);
  const [commentText, setCommentText] = useState("");
  const [suggestion, setSuggestion] = useState(false);

  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const sentinelRef = useRef<HTMLDivElement | null>(null);

  async function load(cursor?: number) {
    const page = await communityApi.list(cursor);
    setPosts((prev) => (cursor ? [...prev, ...page.items] : page.items));
    setBefore(page.nextBefore);
  }

  async function loadComments(id: number, cursor?: number) {
    const page = await communityApi.comments(id, cursor);
    setComments((prev) => (cursor ? [...prev, ...page.items] : page.items));
    setCommentBefore(page.nextBefore);
  }

  useEffect(() => {
    let active = true;
    communityApi
      .list()
      .then((data) => {
        if (active) {
          setPosts(data.items);
          setBefore(data.nextBefore);
        }
      })
      .catch((e) => {
        if (active) setError(message(e));
      })
      .finally(() => {
        if (active) setBusy(false);
      });

    api.analysis
      .list()
      .then((items) => {
        if (!active) return;
        setHistory(items);
        const id = Number(new URLSearchParams(window.location.search).get("analysisId"));
        if (items.some((x) => x.id === id)) setSelected(id);
      })
      .catch(() => {});

    return () => {
      active = false;
    };
  }, []);

  // Tự động lướt tải thêm bài cũ khi cuộn tới đáy bảng tin
  useEffect(() => {
    const node = sentinelRef.current;
    if (!node || before === null) return;
    const observer = new IntersectionObserver(
      (entries) => {
        if (entries[0]?.isIntersecting && !busy && !loadingMore && before !== null) {
          setLoadingMore(true);
          communityApi
            .list(before)
            .then((page) => {
              setPosts((prev) => [...prev, ...page.items]);
              setBefore(page.nextBefore);
            })
            .catch((e) => setError(message(e)))
            .finally(() => setLoadingMore(false));
        }
      },
      { rootMargin: "220px" }
    );
    observer.observe(node);
    return () => observer.disconnect();
  }, [before, busy, loadingMore]);

  useEffect(() => {
    return () => {
      if (imagePreview) URL.revokeObjectURL(imagePreview);
    };
  }, [imagePreview]);

  function onPickImage(file: File | null) {
    if (!file) return;
    if (!file.type.startsWith("image/")) {
      setError("Vui lòng chọn file hình ảnh (JPG, PNG, WEBP, GIF).");
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      setError("Ảnh tối đa 10MB.");
      return;
    }
    setError("");
    if (imagePreview) URL.revokeObjectURL(imagePreview);
    setImageFile(file);
    setImagePreview(URL.createObjectURL(file));
    setRemoveExistingImage(false);
  }

  function clearSelectedImage() {
    if (imagePreview) URL.revokeObjectURL(imagePreview);
    setImageFile(null);
    setImagePreview("");
    if (fileInputRef.current) fileInputRef.current.value = "";
    if (existingImageUrl) setRemoveExistingImage(true);
  }

  async function action(fn: () => Promise<void>) {
    setBusy(true);
    setError("");
    try {
      await fn();
    } catch (e) {
      setError(message(e));
    } finally {
      setBusy(false);
    }
  }

  function edit(post: FeedPost, draft?: string) {
    clearSelectedImage();
    setEditing(post.id);
    setContent(draft ?? post.content);
    setExistingImageUrl(post.imageUrl || null);
    setRemoveExistingImage(false);
    setSelected(null);
    window.scrollTo({ top: 0, behavior: "smooth" });
    setTimeout(() => document.getElementById("post-content")?.focus(), 180);
  }

  function clearDraft() {
    if (imagePreview) URL.revokeObjectURL(imagePreview);
    setEditing(null);
    setContent("");
    setSelected(null);
    setImageFile(null);
    setImagePreview("");
    setExistingImageUrl(null);
    setRemoveExistingImage(false);
    if (fileInputRef.current) fileInputRef.current.value = "";
  }

  const activePreviewUrl = imagePreview || (!removeExistingImage && existingImageUrl ? toAssetUrl(existingImageUrl) : "");
  const canSubmit = !busy && (Boolean(content.trim()) || Boolean(imageFile) || Boolean(existingImageUrl && !removeExistingImage));

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (!canSubmit) return;

    await action(async () => {
      if (editing == null) {
        if (imageFile) {
          const fd = new FormData();
          fd.append("content", content.trim());
          if (selected != null) fd.append("analysisId", String(selected));
          fd.append("image", imageFile);
          await communityApi.createWithImage(fd);
        } else {
          await communityApi.create(content.trim(), selected);
        }
      } else {
        if (imageFile || removeExistingImage) {
          const fd = new FormData();
          fd.append("content", content.trim());
          if (imageFile) fd.append("image", imageFile);
          if (removeExistingImage) fd.append("removeImage", "true");
          await communityApi.editWithImage(editing, fd);
        } else {
          await communityApi.edit(editing, content.trim());
        }
      }
      clearDraft();
      await load();
    });
  }

  return (
    <section className="page social-feed-page">
      <div className="social-feed-shell">
        <div className="social-feed-header between">
          <div>
            <p className="page-eyebrow">Cộng đồng tập luyện</p>
            <h1 className="page-title">Bảng tin</h1>
            <p className="page-subtitle">
              Chia sẻ ảnh buổi tập, kết quả đếm rep và trao đổi kinh nghiệm chỉnh tư thế
            </p>
          </div>
          <button type="button" className="btn secondary compact-btn" disabled={busy} onClick={() => action(() => load())}>
            <RefreshCw size={15} strokeWidth={1.5} /> Làm mới
          </button>
        </div>

        <form className="card social-composer" onSubmit={handleSubmit}>
          <div className="between" style={{ marginBottom: 8 }}>
            <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>
              {editing == null ? "Bài viết mới" : "Chỉnh sửa bài viết"}
            </strong>
            {editing != null && (
              <button type="button" className="btn ghost compact-btn" onClick={clearDraft}>
                <X size={14} strokeWidth={1.5} /> Hủy sửa
              </button>
            )}
          </div>

          <textarea
            id="post-content"
            className="textarea social-textarea"
            value={content}
            maxLength={1500}
            onChange={(e) => setContent(e.target.value)}
            placeholder="Chia sẻ buổi tập hôm nay, cảm nhận hoặc mẹo giữ form của bạn..."
          />

          {/* Khu vực xem trước ảnh buổi tập từ máy tính */}
          {activePreviewUrl && (
            <div className="social-image-preview">
              <img src={activePreviewUrl} alt="Ảnh buổi tập xem trước" />
              <button
                type="button"
                className="social-image-remove"
                onClick={clearSelectedImage}
                title="Gỡ ảnh này"
              >
                <X size={16} /> Gỡ ảnh
              </button>
            </div>
          )}

          <input
            ref={fileInputRef}
            type="file"
            accept="image/jpeg,image/png,image/webp,image/gif"
            style={{ display: "none" }}
            onChange={(e) => onPickImage(e.target.files?.[0] ?? null)}
          />

          <div className="social-composer-bar">
            <div className="row" style={{ gap: 10, flex: 1 }}>
              <button
                type="button"
                className="btn secondary compact-btn"
                onClick={() => fileInputRef.current?.click()}
              >
                <ImagePlus size={16} /> {activePreviewUrl ? "Đổi ảnh buổi tập" : "Thêm ảnh từ máy"}
              </button>

              {editing == null && (
                <select
                  className="select social-workout-select"
                  aria-label="Đính kèm tóm tắt buổi tập"
                  value={selected ?? ""}
                  onChange={(e) => setSelected(e.target.value ? Number(e.target.value) : null)}
                >
                  <option value="">+ Đính kèm kết quả tập (tùy chọn)</option>
                  {history.map((x) => (
                    <option key={x.id} value={x.id}>
                      {x.exerciseName || "Bài tập"} · {x.totalReps} rep · {dateLabel(x.createdAt)}
                    </option>
                  ))}
                </select>
              )}
            </div>

            <button className="btn compact-btn" disabled={!canSubmit}>
              <Send size={15} /> {editing == null ? "Đăng bài" : "Lưu thay đổi"}
            </button>
          </div>
        </form>

        {error && <p role="alert" className="notice error">{error}</p>}
        {!posts.length && !busy && (
          <div className="card" style={{ textAlign: "center", padding: "36px 22px" }}>
            <p className="muted" style={{ margin: 0 }}>Chưa có bài viết nào. Hãy là người đầu tiên chia sẻ ảnh buổi tập hôm nay!</p>
          </div>
        )}

        {/* Bảng lướt các bài đăng */}
        <div className="social-stream">
          {posts.map((post) => (
            <article className="card social-post-card" key={post.id}>
              <div className="between">
                <div className="row" style={{ gap: 11 }}>
                  <div className="social-avatar">{avatarLetter(post.author)}</div>
                  <div>
                    <div className="row" style={{ gap: 8 }}>
                      <strong style={{ color: "#f8fbff" }}>{post.author}</strong>
                      {post.isMine && <span className="badge blue" style={{ padding: "2px 8px", fontSize: 11 }}>Bạn</span>}
                    </div>
                    <div className="muted small">
                      {dateLabel(post.createdAt)}
                      {post.updatedAt ? " · Đã chỉnh sửa" : ""}
                    </div>
                  </div>
                </div>

                {post.isMine && (
                  <div className="row" style={{ gap: 6 }}>
                    <button type="button" className="btn ghost icon-only-btn" title="Sửa bài viết" disabled={busy} onClick={() => edit(post)}>
                      <Pencil size={15} />
                    </button>
                    <button
                      type="button"
                      className="btn ghost icon-only-btn"
                      title="Xóa bài viết"
                      disabled={busy}
                      onClick={() => {
                        if (!window.confirm("Xóa bài viết này và các bình luận?")) return;
                        void action(async () => {
                          await communityApi.remove(post.id);
                          if (editing === post.id) clearDraft();
                          setPosts((items) => items.filter((item) => item.id !== post.id));
                        });
                      }}
                    >
                      <Trash2 size={15} />
                    </button>
                  </div>
                )}
              </div>

              {post.content && <p className="feed-content">{post.content}</p>}

              {post.exerciseName && (
                <div className="feed-summary row" style={{ gap: 8 }}>
                  <Dumbbell size={15} strokeWidth={1.5} className="muted" />
                  <span>
                    <strong style={{ color: "var(--text-strong)", fontWeight: 500 }}>{post.exerciseName}</strong>
                    <span className="mono muted"> · {post.reps ?? 0} rep · {Math.round(post.durationSeconds ?? 0)}s</span>
                  </span>
                </div>
              )}

              {post.imageUrl && (
                <div className="social-post-media" onClick={() => setLightboxUrl(toAssetUrl(post.imageUrl))}>
                  <img src={toAssetUrl(post.imageUrl)} alt={`Ảnh buổi tập của ${post.author}`} loading="lazy" />
                </div>
              )}

              <div className="social-post-actions">
                <button
                  type="button"
                  className={`social-action-btn ${post.liked ? "liked" : ""}`}
                  disabled={busy}
                  aria-pressed={post.liked}
                  onClick={() =>
                    action(async () => {
                      await communityApi.like(post.id, post.liked);
                      setPosts((items) =>
                        items.map((item) =>
                          item.id === post.id
                            ? {
                                ...item,
                                liked: !item.liked,
                                likeCount: Math.max(0, item.likeCount + (item.liked ? -1 : 1))
                              }
                            : item
                        )
                      );
                    })
                  }
                >
                  <Heart size={16} fill={post.liked ? "currentColor" : "none"} />
                  <span>{post.liked ? "Đã thích" : "Thích"} · {post.likeCount}</span>
                </button>

                <button
                  type="button"
                  className={`social-action-btn ${open === post.id ? "active" : ""}`}
                  disabled={busy}
                  onClick={() => {
                    if (open === post.id) {
                      setOpen(null);
                      return;
                    }
                    setComments([]);
                    setCommentText("");
                    setSuggestion(false);
                    setCommentBefore(null);
                    setOpen(post.id);
                    void action(() => loadComments(post.id));
                  }}
                >
                  <MessageCircle size={16} />
                  <span>Bình luận · {post.commentCount}</span>
                </button>
              </div>

              {open === post.id && (
                <div className="social-comments-box">
                  {comments.map((c) => (
                    <div key={c.id} className="feed-comment">
                      <div className="between">
                        <div className="row" style={{ gap: 8 }}>
                          <strong>{c.author}</strong>
                          {c.isSuggestion && (
                            <span className="badge yellow">
                              Góp ý kỹ thuật
                            </span>
                          )}
                        </div>
                        <div className="row" style={{ gap: 6 }}>
                          {post.isMine && c.isSuggestion && (
                            <button type="button" className="btn secondary compact-btn" onClick={() => edit(post, c.content)}>
                              Dùng làm bản nháp
                            </button>
                          )}
                          {c.isMine && (
                            <button
                              type="button"
                              className="btn ghost compact-btn"
                              disabled={busy}
                              onClick={() =>
                                action(async () => {
                                  await communityApi.deleteComment(post.id, c.id);
                                  setComments((items) => items.filter((item) => item.id !== c.id));
                                  setPosts((items) =>
                                    items.map((item) =>
                                      item.id === post.id ? { ...item, commentCount: Math.max(0, item.commentCount - 1) } : item
                                    )
                                  );
                                })
                              }
                            >
                              Xóa
                            </button>
                          )}
                        </div>
                      </div>
                      <p className="feed-content" style={{ margin: "6px 0 0" }}>{c.content}</p>
                    </div>
                  ))}

                  {commentBefore !== null && (
                    <button type="button" className="btn ghost compact-btn" disabled={busy} onClick={() => action(() => loadComments(post.id, commentBefore))}>
                      Xem bình luận cũ hơn
                    </button>
                  )}

                  <form
                    className="social-comment-form"
                    onSubmit={(e) => {
                      e.preventDefault();
                      if (!commentText.trim() || busy) return;
                      void action(async () => {
                        await communityApi.comment(post.id, commentText, suggestion);
                        setCommentText("");
                        setSuggestion(false);
                        setPosts((items) =>
                          items.map((item) => (item.id === post.id ? { ...item, commentCount: item.commentCount + 1 } : item))
                        );
                        await loadComments(post.id);
                      });
                    }}
                  >
                    <input
                      className="input"
                      aria-label="Nội dung bình luận"
                      placeholder="Viết bình luận hoặc lời khuyên tập luyện..."
                      maxLength={500}
                      value={commentText}
                      onChange={(e) => setCommentText(e.target.value)}
                      required
                    />
                    <div className="between" style={{ marginTop: 8 }}>
                      <label className="row small muted" style={{ gap: 6, cursor: "pointer" }}>
                        <input type="checkbox" checked={suggestion} onChange={(e) => setSuggestion(e.target.checked)} />
                        Đánh dấu là góp ý chỉnh sửa
                      </label>
                      <button className="btn compact-btn" disabled={busy || !commentText.trim()}>
                        <Send size={14} /> Gửi
                      </button>
                    </div>
                  </form>
                </div>
              )}
            </article>
          ))}
        </div>

        <div ref={sentinelRef} style={{ height: 8 }} />
        {loadingMore && <div className="muted small" style={{ textAlign: "center", padding: 12 }}>Đang tải thêm bài viết...</div>}
        {before !== null && !loadingMore && (
          <div style={{ textAlign: "center" }}>
            <button className="btn secondary compact-btn" disabled={busy} onClick={() => action(() => load(before))}>
              Xem thêm bài cũ hơn
            </button>
          </div>
        )}
      </div>

      {lightboxUrl && (
        <div className="lightbox-backdrop" onClick={() => setLightboxUrl(null)}>
          <button type="button" className="lightbox-close" onClick={() => setLightboxUrl(null)} aria-label="Đóng ảnh">
            <X size={20} />
          </button>
          <img src={lightboxUrl} alt="Ảnh buổi tập phóng to" onClick={(e) => e.stopPropagation()} />
        </div>
      )}
    </section>
  );
}
