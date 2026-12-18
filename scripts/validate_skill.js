#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
  "id": "245",
  "slug": "aut-calendar-meeting-prep-briefs",
  "title": "Automated Daily Calendar Briefings and Pre-Meeting Context Packs",
  "description": "Builds automated morning calendar digests and pre-meeting context packs by combining ICS/Google Calendar events with attendee notes, open tasks, and recent email/CRM context.",
  "category": "Workflow Automation & Scripting",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Calendar Source",
      "detail": "Google Calendar API, Microsoft Graph, CalDAV, or read-only `.ics` feed URLs, plus target IANA timezone."
    },
    {
      "field": "Context Sources",
      "detail": "Optional sources for attendee lookup: recent emails, CRM/Notion notes, or local Markdown meeting logs."
    },
    {
      "field": "Delivery Channel & Timing",
      "detail": "Morning digest time + channel (Slack DM, Telegram, Email, or Obsidian daily note) and optional T-15m trigger."
    },
    {
      "field": "Filtering Rules",
      "detail": "Calendars to include/exclude, declined event handling, and minimum criteria for generating attendee context."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Fetch and Expand Calendar Events",
      "actions": [
        "Query events for `[today_00:00, today_23:59]` with `singleEvents=true` (Google) or `recurring-ical-events` (ICS) so recurring series expand accurately.",
        "Filter out `status == 'cancelled'` and events where the user's response status is `declined`."
      ]
    },
    {
      "stepTitle": "Detect Conflicts, Gaps, and Video Links",
      "actions": [
        "Sort timed events chronologically and flag overlapping intervals as `[CONFLICT]`.",
        "Extract Zoom/Google Meet/Teams URLs from `hangoutLink`, `conferenceData`, `location`, or `description`."
      ]
    },
    {
      "stepTitle": "Enrich External Meetings with Context",
      "actions": [
        "Identify external attendees (domain != user's domain) and fetch the latest 2-3 email subjects or local meeting note links.",
        "Keep context snippets concise (<= 2 lines per attendee) so the briefing remains scannable in 60 seconds."
      ]
    },
    {
      "stepTitle": "Render Digest and Deliver Idempotently",
      "actions": [
        "Format the briefing with sections: `Alerts (Conflicts/Missing Links)`, `Schedule`, `Focus Windows`, and `Prep Context`.",
        "Record a daily delivery marker (`YYYY-MM-DD` in state store) so cron retries never send duplicate morning briefings."
      ]
    },
    {
      "stepTitle": "Test Edge Cases",
      "actions": [
        "Test with all-day events, multi-day events, DST transitions, and zero-meeting days.",
        "Verify `--dry-run` prints the rendered briefing to stdout without posting to Slack/email."
      ]
    }
  ],
  "rules": [
    "Timezone rule: always use IANA zone names (`tzinfo=ZoneInfo(...)`) rather than fixed UTC offsets so DST shifts never break briefing times.",
    "Overlap detection: two sorted events A and B overlap iff `A.end > B.start` (ignore all-day events in overlap checks).",
    "Idempotency key: store `briefing_sent:<YYYY-MM-DD>` before/upon send to prevent duplicate morning messages.",
    "Zero-meeting handling: still send a concise 'No meetings today - full focus day' confirmation or suppress per user preference."
  ],
  "pitfalls": [
    "Forgetting `singleEvents=true` on Google Calendar API, causing recurring meetings to show only their original start date from months ago.",
    "Treating all-day ICS events (`VALUE=DATE`) as midnight UTC and shifting them into the previous day in local time.",
    "Including declined or cancelled meetings in the morning briefing."
  ],
  "checklist": [
    "Calendar fetcher expanding recurring events in explicit IANA timezone.",
    "Conflict, missing-link, and focus-block analyzer.",
    "Concise formatted digest with idempotent daily delivery guard.",
    "Verified `--dry-run` output across all-day, overlapping, and zero-meeting test cases."
  ]
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
