#!/usr/bin/env python3
"""Python runner and input validator for aut-calendar-meeting-prep-briefs."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
