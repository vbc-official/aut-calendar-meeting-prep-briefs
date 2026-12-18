<#
.SYNOPSIS
PowerShell runner for standalone skill repository aut-calendar-meeting-prep-briefs.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aut-calendar-meeting-prep-briefs'
)

$ErrorActionPreference = 'Stop'
$SkillId = '245'
$SkillSlug = 'aut-calendar-meeting-prep-briefs'
$RepoUrl = 'https://github.com/vbc-official/aut-calendar-meeting-prep-briefs.git'

$RequiredInputs = @(
    @{ Field = 'Calendar Source'; Detail = 'Google Calendar API, Microsoft Graph, CalDAV, or read-only `.ics` feed URLs, plus target IANA timezone.' },
    @{ Field = 'Context Sources'; Detail = 'Optional sources for attendee lookup: recent emails, CRM/Notion notes, or local Markdown meeting logs.' },
    @{ Field = 'Delivery Channel & Timing'; Detail = 'Morning digest time + channel (Slack DM, Telegram, Email, or Obsidian daily note) and optional T-15m trigger.' },
    @{ Field = 'Filtering Rules'; Detail = 'Calendars to include/exclude, declined event handling, and minimum criteria for generating attendee context.' }
)
$Checklist = @(
    'Calendar fetcher expanding recurring events in explicit IANA timezone.',
    'Conflict, missing-link, and focus-block analyzer.',
    'Concise formatted digest with idempotent daily delivery guard.',
    'Verified `--dry-run` output across all-day, overlapping, and zero-meeting test cases.'
)

$WorkflowSteps = @(
    @{ Step = 'Fetch and Expand Calendar Events'; Actions = @('Query events for `[today_00:00, today_23:59]` with `singleEvents=true` (Google) or `recurring-ical-events` (ICS) so recurring series expand accurately.', 'Filter out `status == ''cancelled''` and events where the user''s response status is `declined`.') },
    @{ Step = 'Detect Conflicts, Gaps, and Video Links'; Actions = @('Sort timed events chronologically and flag overlapping intervals as `[CONFLICT]`.', 'Extract Zoom/Google Meet/Teams URLs from `hangoutLink`, `conferenceData`, `location`, or `description`.') },
    @{ Step = 'Enrich External Meetings with Context'; Actions = @('Identify external attendees (domain != user''s domain) and fetch the latest 2-3 email subjects or local meeting note links.', 'Keep context snippets concise (<= 2 lines per attendee) so the briefing remains scannable in 60 seconds.') },
    @{ Step = 'Render Digest and Deliver Idempotently'; Actions = @('Format the briefing with sections: `Alerts (Conflicts/Missing Links)`, `Schedule`, `Focus Windows`, and `Prep Context`.', 'Record a daily delivery marker (`YYYY-MM-DD` in state store) so cron retries never send duplicate morning briefings.') },
    @{ Step = 'Test Edge Cases'; Actions = @('Test with all-day events, multi-day events, DST transitions, and zero-meeting days.', 'Verify `--dry-run` prints the rendered briefing to stdout without posting to Slack/email.') }
)
$Rules = @(
    'Timezone rule: always use IANA zone names (`tzinfo=ZoneInfo(...)`) rather than fixed UTC offsets so DST shifts never break briefing times.',
    'Overlap detection: two sorted events A and B overlap iff `A.end > B.start` (ignore all-day events in overlap checks).',
    'Idempotency key: store `briefing_sent:<YYYY-MM-DD>` before/upon send to prevent duplicate morning messages.',
    'Zero-meeting handling: still send a concise ''No meetings today - full focus day'' confirmation or suppress per user preference.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Automated Daily Calendar Briefings and Pre-Meeting Context Packs'
            Category = 'Workflow Automation & Scripting'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
