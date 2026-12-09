#!/usr/bin/env bash
# Claude Code status line: model, context used, plan limits, API-equivalent cost, duration.
#
#   Opus 5.5 | ctx 10% | 5h 6% | wk 32% | ~$0.34 API | 3m
#
# Setup:
#   1. Save as ~/.claude/statusline.sh and run: chmod +x ~/.claude/statusline.sh
#   2. Open ~/.claude/settings.json and add the "statusLine" entry inside the outer { }.
#      If the file is new or empty, it should look like this:
#        {
#          "statusLine": { "type": "command", "command": "~/.claude/statusline.sh" }
#        }
#      If it already has settings, put a comma after the last one, then add the line.
#   3. Needs jq (Mac: brew install jq, Ubuntu/Debian: sudo apt install jq).
#      The new status line shows up at the bottom of Claude Code.
#
# Fields:
#   ctx    how full the context window is
#   5h/wk  how much of your 5-hour and weekly plan limits you've used (shown on plans that have them)
#   ~$     what this session would cost at API prices, not what you pay on a subscription
#
# To see every field Claude Code sends, run with STATUSLINE_DEBUG=1 and open
# ~/.claude/statusline-last.json.

input=$(cat)
[ -n "$STATUSLINE_DEBUG" ] && printf '%s' "$input" > ~/.claude/statusline-last.json

# One jq call: build the line, skipping anything Claude Code didn't send.
jq -r '
  def pct: if . == null then empty else (. | floor | tostring) + "%" end;
  [
    (.model.display_name // "?"),
    (.context_window.used_percentage | pct | "ctx " + .),
    (.rate_limits.five_hour.used_percentage | pct | "5h " + .),
    (.rate_limits.seven_day.used_percentage | pct | "wk " + .),
    ("~$" + ((.cost.total_cost_usd // 0) * 100 | round / 100 | tostring
             | if test("\\.") then (if test("\\.[0-9]$") then . + "0" else . end) else . + ".00" end) + " API"),
    ((.cost.total_duration_ms // 0) / 60000 | floor
      | if . >= 60 then "\(. / 60 | floor)h \(. % 60)m" else "\(.)m" end)
  ] | join(" | ")
' <<<"$input"
