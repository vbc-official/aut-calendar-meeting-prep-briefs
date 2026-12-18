# Automated Daily Calendar Briefings and Pre-Meeting Context Packs (Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp)

> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-calendar-meeting-prep-briefs` | **License:** MIT

- **EN:** Builds automated morning calendar digests and pre-meeting context packs by combining ICS/Google Calendar events with attendee notes, open tasks, and recent email/CRM context.
- **VI:** **Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp** - Xây dựng hệ thống tự động tổng hợp lịch họp đầu ngày và hồ sơ bối cảnh trước cuộc họp từ sự kiện ICS/Google Calendar kết hợp ghi chú người tham dự, công việc mở và ngữ cảnh email/CRM.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Automated Daily Calendar Briefings and Pre-Meeting Context Packs** (**Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Delivering a clean 7:30 AM daily schedule summary with meeting links, prep status, and focus-time blocks.
- Generating 15-minute-before-meeting context packs pulling the last 3 emails or notes for external attendees.
- Detecting double-bookings, missing video links, or unconfirmed external meetings ahead of time.
- Sending briefings to Slack DM, Telegram, email, or a daily Markdown note in Obsidian/Notion.

**Sample Prompts (EN / VI):**
- *"Use `aut-calendar-meeting-prep-briefs` to execute Automated Daily Calendar Briefings and Pre-Meeting Context Packs for my current project."*
- *"Áp dụng skill `aut-calendar-meeting-prep-briefs` (Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Automated Daily Calendar Briefings and Pre-Meeting Context Packs."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Normalize all event timestamps to the user's explicit IANA timezone (e.g., `Asia/Ho_Chi_Minh`, `America/New_York`) and handle all-day events separately.
- Respect privacy boundaries: keep attendee context local or within authorized workspace APIs; never leak private calendar details to public channels.
- De-noise recurring standups or focus blocks from deep context-pack generation unless requested.
- Include direct one-click join links (Zoom/Meet/Teams) and conflict/gap highlights at the top of the digest.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Calendar Source** | Google Calendar API, Microsoft Graph, CalDAV, or read-only `.ics` feed URLs, plus target IANA timezone. |
| **Context Sources** | Optional sources for attendee lookup: recent emails, CRM/Notion notes, or local Markdown meeting logs. |
| **Delivery Channel & Timing** | Morning digest time + channel (Slack DM, Telegram, Email, or Obsidian daily note) and optional T-15m trigger. |
| **Filtering Rules** | Calendars to include/exclude, declined event handling, and minimum criteria for generating attendee context. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Calendar Source": "<Google Calendar API, Microsoft Graph, CalDAV, or>",
  "Context Sources": "<Optional sources for attendee lookup: recent ema>",
  "Delivery Channel & Timing": "<Morning digest time + channel (Slack DM, Telegra>",
  "Filtering Rules": "<Calendars to include/exclude, declined event han>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Fetch and Expand Calendar Events
  - Query events for `[today_00:00, today_23:59]` with `singleEvents=true` (Google) or `recurring-ical-events` (ICS) so recurring series expand accurately.
  - Filter out `status == 'cancelled'` and events where the user's response status is `declined`.

### Step 2: Detect Conflicts, Gaps, and Video Links
  - Sort timed events chronologically and flag overlapping intervals as `[CONFLICT]`.
  - Extract Zoom/Google Meet/Teams URLs from `hangoutLink`, `conferenceData`, `location`, or `description`.

### Step 3: Enrich External Meetings with Context
  - Identify external attendees (domain != user's domain) and fetch the latest 2-3 email subjects or local meeting note links.
  - Keep context snippets concise (<= 2 lines per attendee) so the briefing remains scannable in 60 seconds.

### Step 4: Render Digest and Deliver Idempotently
  - Format the briefing with sections: `Alerts (Conflicts/Missing Links)`, `Schedule`, `Focus Windows`, and `Prep Context`.
  - Record a daily delivery marker (`YYYY-MM-DD` in state store) so cron retries never send duplicate morning briefings.

### Step 5: Test Edge Cases
  - Test with all-day events, multi-day events, DST transitions, and zero-meeting days.
  - Verify `--dry-run` prints the rendered briefing to stdout without posting to Slack/email.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Timezone rule: always use IANA zone names (`tzinfo=ZoneInfo(...)`) rather than fixed UTC offsets so DST shifts never break briefing times.
- Overlap detection: two sorted events A and B overlap iff `A.end > B.start` (ignore all-day events in overlap checks).
- Idempotency key: store `briefing_sent:<YYYY-MM-DD>` before/upon send to prevent duplicate morning messages.
- Zero-meeting handling: still send a concise 'No meetings today - full focus day' confirmation or suppress per user preference.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Forgetting `singleEvents=true` on Google Calendar API, causing recurring meetings to show only their original start date from months ago.
- [!] Treating all-day ICS events (`VALUE=DATE`) as midnight UTC and shifting them into the previous day in local time.
- [!] Including declined or cancelled meetings in the morning briefing.

### Verification Checklist
- [ ] Calendar fetcher expanding recurring events in explicit IANA timezone.
- [ ] Conflict, missing-link, and focus-block analyzer.
- [ ] Concise formatted digest with idempotent daily delivery guard.
- [ ] Verified `--dry-run` output across all-day, overlapping, and zero-meeting test cases.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/aut-calendar-meeting-prep-briefs.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\aut-calendar-meeting-prep-briefs` (Windows) or `~/.gemini/config/plugins/aut-calendar-meeting-prep-briefs` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/aut-calendar-meeting-prep-briefs/` into `.agents/skills/aut-calendar-meeting-prep-briefs` or `.claude/skills/aut-calendar-meeting-prep-briefs`.

### Repository Layout / Cấu trúc tệp
```text
aut-calendar-meeting-prep-briefs/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/aut-calendar-meeting-prep-briefs/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
