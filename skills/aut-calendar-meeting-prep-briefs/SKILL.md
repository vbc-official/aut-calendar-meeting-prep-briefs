---
name: aut-calendar-meeting-prep-briefs
description: >-
  Use when: Delivering a clean 7:30 AM daily schedule summary with meeting links, prep status, and focus-time blocks. Builds automated morning calendar digests and pre-meeting context packs by combining ICS/Google Calendar events with attendee notes, open tasks, and recent email/CRM context. Produces: Calendar fetcher expanding recurring events in explicit IANA timezone. | Kích hoạt khi cần: Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp - Xây dựng hệ thống tự động tổng hợp lịch họp đầu ngày và hồ sơ bối cảnh trước cuộc họp từ sự kiện ICS/Google Calendar kết hợp ghi chú người tham dự, công việc mở và ngữ cảnh email/CRM..
---

# Automated Daily Calendar Briefings and Pre-Meeting Context Packs (Tự động gửi lịch trình buổi sáng và tài liệu chuẩn bị trước cuộc họp)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-calendar-meeting-prep-briefs`
> **VI Summary:** Xây dựng hệ thống tự động tổng hợp lịch họp đầu ngày và hồ sơ bối cảnh trước cuộc họp từ sự kiện ICS/Google Calendar kết hợp ghi chú người tham dự, công việc mở và ngữ cảnh email/CRM.

## 1. When to Use / Khi nào kích hoạt
- Delivering a clean 7:30 AM daily schedule summary with meeting links, prep status, and focus-time blocks.
- Generating 15-minute-before-meeting context packs pulling the last 3 emails or notes for external attendees.
- Detecting double-bookings, missing video links, or unconfirmed external meetings ahead of time.
- Sending briefings to Slack DM, Telegram, email, or a daily Markdown note in Obsidian/Notion.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Normalize all event timestamps to the user's explicit IANA timezone (e.g., `Asia/Ho_Chi_Minh`, `America/New_York`) and handle all-day events separately.
- Respect privacy boundaries: keep attendee context local or within authorized workspace APIs; never leak private calendar details to public channels.
- De-noise recurring standups or focus blocks from deep context-pack generation unless requested.
- Include direct one-click join links (Zoom/Meet/Teams) and conflict/gap highlights at the top of the digest.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Calendar Source** | Google Calendar API, Microsoft Graph, CalDAV, or read-only `.ics` feed URLs, plus target IANA timezone. |
| **Context Sources** | Optional sources for attendee lookup: recent emails, CRM/Notion notes, or local Markdown meeting logs. |
| **Delivery Channel & Timing** | Morning digest time + channel (Slack DM, Telegram, Email, or Obsidian daily note) and optional T-15m trigger. |
| **Filtering Rules** | Calendars to include/exclude, declined event handling, and minimum criteria for generating attendee context. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Timezone rule: always use IANA zone names (`tzinfo=ZoneInfo(...)`) rather than fixed UTC offsets so DST shifts never break briefing times.
- Overlap detection: two sorted events A and B overlap iff `A.end > B.start` (ignore all-day events in overlap checks).
- Idempotency key: store `briefing_sent:<YYYY-MM-DD>` before/upon send to prevent duplicate morning messages.
- Zero-meeting handling: still send a concise 'No meetings today - full focus day' confirmation or suppress per user preference.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Forgetting `singleEvents=true` on Google Calendar API, causing recurring meetings to show only their original start date from months ago.
- [!] Treating all-day ICS events (`VALUE=DATE`) as midnight UTC and shifting them into the previous day in local time.
- [!] Including declined or cancelled meetings in the morning briefing.

### Verification Checklist
- [ ] Calendar fetcher expanding recurring events in explicit IANA timezone.
- [ ] Conflict, missing-link, and focus-block analyzer.
- [ ] Concise formatted digest with idempotent daily delivery guard.
- [ ] Verified `--dry-run` output across all-day, overlapping, and zero-meeting test cases.
