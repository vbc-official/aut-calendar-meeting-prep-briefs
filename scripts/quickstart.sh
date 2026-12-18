#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="245"
SKILL_SLUG="aut-calendar-meeting-prep-briefs"
REPO_URL="https://github.com/vbc-official/aut-calendar-meeting-prep-briefs.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Calendar Source" "Google Calendar API, Microsoft Graph, CalDAV, or read-only `.ics` feed URLs, plus target IANA timezone."
  printf '  - %s: %s\n' "Context Sources" "Optional sources for attendee lookup: recent emails, CRM/Notion notes, or local Markdown meeting logs."
  printf '  - %s: %s\n' "Delivery Channel & Timing" "Morning digest time + channel (Slack DM, Telegram, Email, or Obsidian daily note) and optional T-15m trigger."
  printf '  - %s: %s\n' "Filtering Rules" "Calendars to include/exclude, declined event handling, and minimum criteria for generating attendee context."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Calendar fetcher expanding recurring events in explicit IANA timezone."
  printf '%s\n' "2. [ ] Conflict, missing-link, and focus-block analyzer."
  printf '%s\n' "3. [ ] Concise formatted digest with idempotent daily delivery guard."
  printf '%s\n' "4. [ ] Verified `--dry-run` output across all-day, overlapping, and zero-meeting test cases."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
