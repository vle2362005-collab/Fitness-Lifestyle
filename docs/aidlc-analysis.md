# Phân tích cơ chế AI-DLC (awslabs/aidlc-workflows)

> Nguồn: https://github.com/awslabs/aidlc-workflows (commit `0966587`, phiên bản 2.12.0).
> Nguồn chính đã đọc: [README.md](https://github.com/awslabs/aidlc-workflows/blob/main/README.md), [AGENTS.md](https://github.com/awslabs/aidlc-workflows/blob/main/AGENTS.md), [conductor.md](https://github.com/awslabs/aidlc-workflows/blob/main/core/aidlc-common/conductor.md), [SKILL.md (Claude)](https://github.com/awslabs/aidlc-workflows/blob/main/harness/claude/skills/aidlc/SKILL.md), [04-phases-and-stages.md](https://github.com/awslabs/aidlc-workflows/blob/main/docs/guide/04-phases-and-stages.md), [workflow-profiles.md](https://github.com/awslabs/aidlc-workflows/blob/main/docs/guide/workflow-profiles.md), [02-plane-architecture.md](https://github.com/awslabs/aidlc-workflows/blob/main/docs/reference/02-plane-architecture.md).

---

## 1. AI-DLC là gì?

**AI-DLC (AI-Driven Development Life Cycle)** là một phương pháp luận + bộ engine của AWS biến các trợ lý AI lập trình (Claude Code, Kiro, Codex, Cursor, opencode, Copilot) thành một **quy trình phát triển phần mềm có cấu trúc, kiểm chứng được và có audit**. Thay vì "chat rồi sinh code" tự do (dễ mất ngữ cảnh khi dự án lớn), AI-DLC buộc công việc đi qua một chuỗi **giai đoạn → bước → cổng phê duyệt**, mọi quyết định đều được ghi lại thành file.

Ẩn dụ chính mà tác giả dùng là **"nhà máy phần mềm"**:

| Ẩn dụ nhà máy | Khái niệm AI-DLC | Ở đâu trong repo |
|---|---|---|
| Dây chuyền sản xuất | **Scope** (workflow profile) | `core/scopes/*.md` (11 file) |
| Trạm trên dây chuyền | **Stage** | `core/aidlc-common/stages/<phase>/*.md` (33 file) |
| Công nhân tại trạm | **Agent** | `core/agents/*.md` (14 file) |
| Quy định làm việc | **Rules / Memory** | `core/memory/{org,team,project}.md`, `phases/` |
| Máy kiểm tra chất lượng | **Sensor** | `core/sensors/*.md` (6 file) |
| Tài liệu nghề | **Knowledge** | `core/knowledge/aidlc-<agent>/` |
| Quản đốc | **Conductor** (LLM điều phối) | `harness/<tool>/skills/aidlc/SKILL.md` + `conductor.md` |
| Bộ điều khiển trung tâm | **Engine** (TypeScript, deterministic) | `core/tools/aidlc-*.ts` |
| Rào chắn an toàn | **Guards / Hooks** | `core/hooks/aidlc-*.ts` (17 hook) |
| Toà nhà chứa nhà máy | **Harness** (Claude Code, Kiro…) | `harness/<name>/` |

---

## 2. Bốn nguyên tắc cốt lõi (theo thứ tự ưu tiên)

> **"The human drives the engine. Tools for determinism. LLM for knowledge. Human for judgement."**

1. **Con người cầm lái** – người dùng quyết định; engine không bao giờ từ chối yêu cầu rõ ràng của họ (approve, change, skip, jump, stop), chỉ hỏi một lần khi thật sự cần.
2. **Công cụ cho phần tất định (determinism)** – mọi việc "sổ sách" (stage tiếp theo là gì, đã duyệt phiên bản nào, cái gì đã chạy) do **tool/hook TypeScript** làm, không để LLM tự suy diễn.
3. **LLM cho tri thức** – agent mang kiến thức chuyên môn (code, thiết kế, test), đọc hiểu ý người dùng, rồi đưa tham số có cấu trúc cho tool.
4. **Con người cho phán xét** – người dùng quyết định *xây gì* (ý tưởng, spec), *đúng chưa* (mỗi gate), *đánh đổi gì*.

👉 Đây là điểm thiết kế quan trọng nhất: **tách biệt "routing" (engine quyết định) khỏi "chất lượng thực thi" (LLM đảm nhận)**.

---

## 3. Vòng đời: 5 Phase – 33 Stage

```mermaid
flowchart LR
    INIT["0. Initialization (3)\nScaffold, Detect, State Init"] -->|auto| IDEA["1. Ideation (7)\nIntent, Market, Feasibility,\nScope, Team, Mockups, Handoff"]
    IDEA -->|Verification Gate 1| INC["2. Inception (9)\nReverse Eng, Practices, Requirements,\nUser Stories, Mockups, Domain Design,\nUnits, Contracts, Delivery Planning"]
    INC -->|Verification Gate 2| CON["3. Construction (7)\nFunctional/NFR/Infra Design,\nCode Gen (per Unit), Build and Test, CI"]
    CON -->|Verification Gate 3| OPS["4. Operation (7)\nDeploy Pipeline, Env, Deploy,\nObservability, Incident, Perf, Feedback"]
    OPS -.->|Feedback loop| IDEA
```

| Phase | Mục đích | Stage tiêu biểu & agent dẫn dắt |
|---|---|---|
| **0. Initialization** | Tạo thư mục record, phát hiện workspace (greenfield/brownfield), khởi tạo state | Chạy tất định trong 1 lệnh `aidlc-utility intent-create`, không cần LLM |
| **1. Ideation** | Biến ý định mơ hồ thành ý tưởng rõ ràng | Intent Capture (product), Feasibility (architect), Scope Definition |
| **2. Inception** | Biến ý tưởng thành **spec + plan** | Reverse Engineering (developer→architect, nếu brownfield), Requirements Analysis (product), Units Generation (architect, tạo DAG các Unit), Delivery Planning (delivery, tạo `bolt-plan.md`) |
| **3. Construction** | Xây code theo từng **Unit** | Functional/NFR/Infra Design → **Code Generation** (developer, có *Plan Approval*) → Build and Test (quality) → CI Pipeline |
| **4. Operation** | Triển khai & vận hành | Deployment, Observability, Incident Response, Performance, Feedback |

**Đặc điểm quan trọng:**
- Không phải waterfall: có thể **jump** (`/aidlc --stage <name>`) tiến/lùi; quay lại sẽ reopen stage đó và các stage sau (Keep / Modify / Redo).
- Mỗi stage khai báo **`consumes`** (đầu vào) và **`produces`** (artifact đầu ra) → tạo chuỗi truy vết (traceability).
- Ở mỗi ranh giới phase có **Verification Gate** kiểm tra tự động: artifact đủ chưa, liên kết truy vết (vd. mỗi `FR` có story) còn nguyên không.
- Construction lặp theo **Unit** (unit-major: từng Unit đi hết design→code; hoặc stage-major/swarm: song song nhiều Unit bằng git worktree).
- **Walking skeleton**: Unit đầu tiên là lát cắt tích hợp nhỏ nhất chạy end-to-end, phải được duyệt trước khi làm các Unit khác.

### Chế độ thực thi (topology) của stage

| Mode | Số stage | Mô tả |
|---|---|---|
| Inline | 29 | Conductor "đội mũ" lead agent, làm ngay trong chat |
| Subagent | 2 (Practices Discovery, Code Generation) | Dispatch sang subagent riêng (hub-and-spoke) |
| Pipeline | 1 (Reverse Engineering) | Developer scan → Architect tổng hợp |
| Mob | 1 (User Stories) | Lead viết nháp, design/developer/quality đóng góp song song |

---

## 4. Giải phẫu một Stage (ví dụ: Requirements Analysis)

File [requirements-analysis.md](https://github.com/awslabs/aidlc-workflows/blob/main/core/aidlc-common/stages/inception/requirements-analysis.md) gồm **frontmatter YAML (máy đọc)** + **các bước Markdown (LLM đọc)**:

```yaml
slug: requirements-analysis
phase: inception
execution: ALWAYS
lead_agent: aidlc-product-agent
reviewer: aidlc-product-lead-agent     # agent review độc lập
review_class: advisory
produces: [requirements, requirements-analysis-questions]
consumes:
  - artifact: intent-statement
  - artifact: architecture  (conditional_on: brownfield)
sensors: [required-sections, upstream-coverage]
scopes: [enterprise, feature, mvp, poc, bugfix, ... express]
```

Các bước chính: nạp ngữ cảnh → phân tích yêu cầu → đánh giá độ đầy đủ theo **6 chiều** (functional, NFR, user scenarios, business, technical, quality) → sinh **file câu hỏi** với tag `[Answer]:` (lựa chọn A/B/C… + X. Other) → phát hiện mơ hồ/mâu thuẫn → câu hỏi follow-up → sinh `requirements.md` với **ID cố định `FR1`, `FR1.2`, `NFR3`** + `traceability.json` → reviewer → sensors → **approval gate** (Approve / Request Changes).

👉 Mấu chốt: **câu hỏi và câu trả lời nằm trong file** (nguồn sự thật), không chỉ trong chat → bền vững qua các phiên.

---

## 5. Cơ chế điều phối: Conductor ↔ Engine (Forwarding Loop)

Đây là "trái tim" của AI-DLC. LLM **không tự quyết định đi đâu tiếp**; nó chạy một vòng lặp tất định:

```mermaid
sequenceDiagram
    participant U as Người dùng
    participant C as Conductor (LLM)
    participant E as Engine (aidlc-orchestrate.ts)
    participant H as Hooks/Guards
    U->>C: /aidlc Build a REST API ...
    loop Forwarding loop
        C->>E: orchestrate next
        E-->>C: Directive JSON (kind: run-stage / ask / print / done ...)
        C->>C: Thực thi đúng 1 bước (đội mũ agent, hỏi, viết artifact)
        C->>H: Ghi file / chạy lệnh
        H-->>C: Cho phép / từ chối (Next: ...)
        C->>U: Approval gate (Approve / Request Changes)
        U-->>C: Approve
        C->>E: orchestrate report --stage X --result approved
    end
    E-->>C: done
```

- **`next`** trả về đúng **một directive JSON** có `kind`: `run-stage`, `ask`, `print`, `error`, `done`, `parked`, `load-steering`, `invoke-swarm`, `notice`.
- **`report`** ghi kết quả vòng đời: `awaiting-approval` → (`rejected` ↔ `revised`)* → `approved`, hoặc `skipped`.
- Conductor **không bao giờ** sửa state trực tiếp (`aidlc-state.ts`); mọi chuyển trạng thái đi qua engine, có hook `state-transition-guard` chặn.
- Directive có trường `narration` / `change_notices` – câu chữ đã soạn sẵn cho người dùng; LLM chỉ đọc lại, không tự kể "engine đang làm gì" (nguyên tắc "quiet in between").
- **Agents không bao giờ gọi nhau** – chỉ conductor giao việc.

---

## 6. Kiến trúc 3 mặt phẳng (mượn từ mạng máy tính)

| Mạng (router/SDN) | AI-DLC |
|---|---|
| **Control plane** (BGP/OSPF tính route) | Stage definitions + rules + sensors → **compile** bằng `aidlc-graph.ts` thành `stage-graph.json` |
| **Data plane** (forward gói tin bằng tra bảng) | Thực thi stage, Bolt, agent; ghi **audit log** → `runtime-graph.json` |
| **Management plane** (CLI, SNMP) | `aidlc doctor`, `--status`, truy vấn audit |

**Ý tưởng then chốt – "compile boundary"**: việc phân giải tốn kém (stage nào thuộc scope nào, rule/sensor nào áp cho stage nào) được làm **một lần** khi cài đặt/cấu hình, đóng gói vào `stage-graph.json`. Lúc chạy, orchestrator chỉ **tra bảng** → nhanh và tất định. Compile chạy dưới lock + ghi file tạm rồi rename nguyên tử.

**Recovery là thuộc tính tự nhiên**: khi phiên chat bị mất/compaction, phiên mới đọc lại 5 nguồn theo thứ tự: *artifact → memory.md → audit log → aidlc-state.md → runtime-graph.json* để tiếp tục đúng chỗ.

---

## 7. Scopes (Workflow Profiles) – chọn "dây chuyền"

| Profile | Dùng khi | Số stage | Depth |
|---|---|---|---|
| `classic` (mặc định) | Kiểu v1: Inception + Construction đến Build&Test | 15 | Standard |
| `express` | Yêu cầu đã rõ, đường ngắn nhất | 7 | Minimal |
| `feature` | Tính năng production, đủ vòng đời | 30 | Standard |
| `enterprise` | Có quy định/kiểm toán | 30 | Comprehensive |
| `mvp` | Bản sản phẩm đầu tiên, bỏ Operation | 20 | Standard |
| `poc` | Thử tính khả thi | 5 | Minimal |
| `bugfix` / `refactor` / `security-patch` | Sửa lỗi / tái cấu trúc / vá CVE | 6–7 | Minimal |
| `infra` | IaC, môi trường | 12 | Standard |
| `workshop` | Lớp học, nhóm | 23 | Standard |

Scope là file Markdown có frontmatter: `depth`, `review_cap`, `guard_policy`, `sensors`, `learnings`, `plan_approval`, `skeleton`, `collaborators`… Ngoài ra còn **Adaptive Composer** (`/aidlc compose "..."`) – agent tự đề xuất route stage riêng cho yêu cầu, người dùng duyệt.

---

## 8. Agents (14)

- **11 chuyên gia miền**: product, design, delivery, architect, aws-platform, compliance, devsecops, developer, quality, pipeline-deploy, operations.
- **2 reviewer** chỉ đọc: product-lead, architecture-reviewer (review độc lập, có hook `reviewer-scope` giới hạn phạm vi đọc và `review-freeze` đóng băng artifact khi review).
- **1 composer**: thiết kế workflow thích ứng.

Mỗi agent là file `.md` với persona, trách nhiệm, `disallowedTools: Task` (không được tự gọi agent khác), nguyên tắc chính, và knowledge riêng trong `core/knowledge/aidlc-<agent>/`.

---

## 9. Rules, Sensors và Vòng học (Learning Loop)

**Rules – chuỗi phân lớp** (cụ thể hơn thắng, trừ Guard Policy `strict` ở org):

```
org.md  →  team.md  →  project.md  →  phases/<phase>.md
```
Chứa: Way of Working (trunk-based, squash-merge), Walking Skeleton, Testing Posture (mặc định test-after), Guard Policy, Deployment, Code Style, Forbidden, Mandated, Corrections.

**Sensors** – kiểm tra tất định (mặc định *advisory*, team có thể đặt *blocking*):
`required-sections`, `upstream-coverage`, `traceability`, `claim-sources`, `linter`, `type-check`. Kết quả ghi `SENSOR_FIRED` / `SENSOR_FAILED` vào audit.

**Learning loop**:
1. Trong stage, conductor ghi **nhật ký `memory.md`** (Interpretation, Deviation, Tradeoff, Open question).
2. Khi người dùng **sửa** điều gì, trước gate hỏi: *"Giữ cho lần sau? – Yes cho project / Yes cho team / No"*.
3. Kiểm tra xung đột với `org.md`, rồi ghi vào `team.md`/`project.md` → **áp dụng từ stage kế tiếp**.

👉 "Một lần sửa tại một trạm trở thành quy tắc thường trực."

---

## 10. Guards & Hooks – rào chắn tất định

17 hook TypeScript gắn vào vòng đời của harness (PreToolUse/PostToolUse/Stop/SessionStart…), ví dụ:

| Hook | Vai trò |
|---|---|
| `aidlc-plan-approval-guard.ts` | Chặn sinh code khi kế hoạch Code Generation chưa được duyệt (gắn với fingerprint của plan) |
| `aidlc-state-transition-guard.ts` | Chặn chuyển trạng thái sai trình tự |
| `aidlc-record-human-turn.ts` | Ghi nhận phê duyệt đến từ tin nhắn thật của người dùng (human presence) |
| `aidlc-reviewer-scope.ts` / `aidlc-review-freeze.ts` | Giới hạn reviewer, đóng băng artifact khi đang review |
| `aidlc-run-sensors.ts` | Chạy sensor |
| `aidlc-continue-workflow.ts` | Stop hook – giữ vòng lặp không dừng giữa chừng |
| `aidlc-session-start.ts` / `-end.ts` | Khôi phục ngữ cảnh phiên |

**Guard Policy** (`strict` / `relaxed` / `off`) quyết định guard "đứng sang một bên" đến mức nào; mỗi lần đứng sang bên đều ghi `GUARD_STOOD_ASIDE` vào audit. Nguyên tắc: guard nhắm vào **hành động của agent**, không bao giờ chặn yêu cầu của **người dùng**.

---

## 11. "One core, many harnesses" – kiến trúc phân phối

```mermaid
flowchart LR
    CORE["core/\n(stages, agents, tools, hooks,\nmemory, sensors, knowledge)"] --> PKG["bun scripts/package.ts"]
    H["harness/<name>/manifest.ts\n+ SKILL.md riêng"] --> PKG
    PKG --> D1[".claude/"]
    PKG --> D2[".kiro/"]
    PKG --> D3[".codex/"]
    PKG --> D4[".cursor/ ... .github/"]
```

- `core/` viết một lần, trung lập; token `{{HARNESS_DIR}}` được thay bằng `.claude`/`.kiro`… khi đóng gói.
- `harness/<name>/` chỉ chứa phần mỏng: manifest, SKILL.md orchestrator, settings/hooks riêng từng công cụ.
- `--check` build hai lần và so sánh từng byte → đảm bảo đóng gói tất định.
- **Plugins** (`plugins/test-pro`) chỉ *thêm* stage/sensor/tool, không ghi đè core.

---

## 12. Cấu trúc dữ liệu trong dự án người dùng

```
<project>/
├── .claude/                 # engine (tools, hooks, skills, agents)
├── aidlc/spaces/default/
│   ├── memory/              # org.md, team.md, project.md, phases/, templates/
│   ├── knowledge/           # tài liệu domain (documents/ + documentkb/)
│   ├── codekb/<repo>/       # kết quả reverse engineering
│   └── intents/<YYMMDD>-<label>/
│       ├── aidlc-state.md   # vị trí hiện tại trong vòng đời
│       ├── audit/           # audit trail (145 loại sự kiện)
│       ├── runtime-graph.json
│       └── inception/requirements-analysis/requirements.md ...
└── src/ ...
```
Mỗi **intent** = một mảnh công việc; **space** = một nhóm/team. Tất cả commit vào git → có lịch sử quyết định đầy đủ.

---

## 13. Đánh giá

**Điểm mạnh**
- Tách bạch rõ **tất định (tool) vs tri thức (LLM) vs phán xét (người)** → giảm "ảo giác quy trình" của LLM.
- **Truy vết end-to-end**: `FR/NFR` ID → stories → units → code → test.
- **Bền vững qua phiên**: mọi thứ ở file + audit log, khôi phục được sau compaction.
- **Có thể cấu hình mà không cần code**: thêm stage/agent/rule/sensor bằng Markdown.
- **Tự học**: sửa sai trở thành quy tắc.
- Đa nền tảng harness, đa OS.

**Hạn chế / lưu ý**
- **Rất nặng**: `aidlc-lib.ts` ~1.7 MB, `aidlc-orchestrate.ts` ~1.5 MB, CHANGELOG ~836 KB; đường cong học tập cao.
- Tốn token/chi phí (nhiều stage, reviewer, câu hỏi); README khuyến nghị model mạnh (Claude Opus 5.5).
- Nhiều ceremony; với dự án sinh viên nên chọn `express`, `mvp` hoặc `classic`.
- Thiên về hệ sinh thái AWS (aws-platform-agent, Bedrock, CDK) dù phương pháp độc lập nhà cung cấp.

---

## 14. Gợi ý áp dụng cho Đồ án Fitness-Lifestyle

Dự án hiện có `backend/`, `web/`, `mobile/`, `docker-compose.yml` → là **brownfield**, AI-DLC sẽ chạy Reverse Engineering trước.

1. Cài: `irm https://github.com/awslabs/aidlc-workflows/releases/latest/download/install.ps1 | iex`
2. Trong `C:\Doanchuyennganh\Fitness-Lifestyle`: `aidlc config --harness <claude|cursor|copilot|...>` rồi `aidlc doctor`.
3. Chọn profile phù hợp:
   - Tính năng mới (vd. "theo dõi calo") → `/aidlc mvp ...` hoặc `/aidlc feature ...`
   - Sửa lỗi → `/aidlc bugfix ...`
   - Muốn nhanh → `/aidlc express ...`
4. Dùng các artifact sinh ra (`requirements.md`, `unit-of-work.md`, `bolt-plan.md`, ADR `decisions.md`, audit trail) làm **tư liệu cho báo cáo đồ án** (chương phân tích yêu cầu, thiết kế, kiểm thử).

> [!WARNING]
> Cài AI-DLC sẽ thêm thư mục harness (vd. `.claude/`), thư mục `aidlc/` và một khối trong `AGENTS.md`/`.gitignore` của dự án. Nên tạo nhánh git riêng trước khi thử.
