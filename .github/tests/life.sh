#!/usr/bin/env bash
# shellcheck disable=SC1010  # "./life done ..." is a subcommand, not the shell keyword
# Tests for the ./life launcher. Run from anywhere: bash .github/tests/life.sh
# Each test runs in a fresh copy of the template, so the repo is never touched.
set -u

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
PASS=0; FAIL=0

days_ago() { date -d "$1 days ago" +%Y-%m-%d 2>/dev/null || date -v-"$1"d +%Y-%m-%d; }
TODAY="$(date +%Y-%m-%d)"

fresh() { # new sandbox with the template; "setup" also applies the Kavya example
  T="$(mktemp -d)"
  cp -R "$REPO/life" "$REPO/AGENTS.md" "$REPO/CLAUDE.md" "$REPO/context.md" \
    "$REPO/current.md" "$REPO/queue.md" "$REPO/week.md" "$REPO/preferences.md" \
    "$REPO/.claude" "$REPO/areas" "$T/"
  # only the tracked setup marker: the dev clone's own local state (.life/*) never leaks into a test
  mkdir -p "$T/.life" && cp "$REPO/.life/SETUP_NEEDED" "$T/.life/"
  if [ "${1:-}" = setup ]; then
    rm "$T/.life/SETUP_NEEDED"; cp "$REPO"/examples/kavya/*.md "$T/"
    # a set-up copy has its "About the person" section filled in
    P="$(grep -v '^<!--' "$REPO/examples/kavya/about-the-person.md")" awk '
      /personal:start/ { print; print ENVIRON["P"]; skip = 1; next } /personal:end/ { skip = 0 } !skip' \
      "$T/AGENTS.md" > "$T/A.tmp" && mv "$T/A.tmp" "$T/AGENTS.md"
  fi
  cd "$T" || exit 1
}
ok()   { PASS=$((PASS + 1)); }
bad()  { FAIL=$((FAIL + 1)); echo "FAIL: $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/    /'; }
has()  { case "$2" in *"$3"*) ok ;; *) bad "$1: expected '$3'" "$2" ;; esac; }
lacks(){ case "$2" in *"$3"*) bad "$1: did not expect '$3'" "$2" ;; *) ok ;; esac; }
crlf() { awk '{printf "%s\r\n", $0}' "$1" > "$1.tmp" && mv "$1.tmp" "$1"; }

# --- status / start before setup
fresh
out="$(./life status 2>&1)"; has "unset status" "$out" "Not set up yet"
out="$(./life start 2>&1)"; lacks "unset start skips context" "$out" "context:"
has "unset ritual is setup" "$(./life ritual)" "ritual: setup"
out="$(./life check 2>&1)"; has "unset check" "$out" "all good"

# --- status after setup
fresh setup
out="$(./life status 2>&1)"
has "status stopped-at" "$out" '  at: `retry_test.go`, test case 3'
has "status stopped joins lines" "$out" 'idempotency key). The fixture needs'
has "status now" "$out" "now[2/3]:
  n1 Retry tests from case 3"
has "status counts" "$out" "counts: next 3 · inbox 2"
has "status review none" "$out" "review: none yet"
has "status ritual" "$out" "ritual: "
has "status next hints" "$out" "next:
  ./life ritual"

echo garbage > .life/last-weekly-review
out="$(./life status 2>&1)"; rc=$?
[ $rc = 0 ] && ok || bad "bad stamp exit $rc" "$out"
lacks "bad stamp no error" "$out" "unbound"
echo $(( $(date +%s) - 8 * 86400 )) > .life/last-weekly-review
has "review due" "$(./life status)" "review: due (last 8 days ago)"
has "ritual offers due review" "$(./life ritual plan-day; ./life ritual)" "review: due (8 days)"
./life reviewed >/dev/null; has "review fresh" "$(./life status)" "review: not due (last 0 days ago)"

printf '# Current\n' > current.md
has "empty log fallback" "$(./life status)" "stopped: none yet"

# --- waiting-on ages
fresh setup
awk -v a="- Ana: form, since $TODAY" -v b="- Landlord, since $(days_ago 1)" \
    -v c="- Refund, since $(days_ago 15)" -v d="- Bank, no date" \
  '{print} /^## Waiting on/{print ""; print a; print b; print c; print d}' queue.md > q && mv q queue.md
out="$(./life status)"
has "age today" "$out" "w1 0 Ana: form, since $TODAY"
has "age 1" "$out" "w2 1 Landlord, since $(days_ago 1)"
has "age 15" "$out" "w3 15 Refund, since $(days_ago 15)"
has "age none" "$out" "w4 - Bank, no date"

# --- add
fresh setup
./life add 'pay \n bill & "rent" 50%' >/dev/null
./life add "$(printf 'two\nlines')" >/dev/null
q="$(cat queue.md)"
has "add keeps backslash" "$q" '- [ ] pay \n bill & "rent" 50% ('
has "add joins lines" "$q" "- [ ] two lines ($TODAY)"
has "add counted" "$(./life status)" "inbox 4"

printf '# Queue\n\n## Now\n\n## Inbox\n' > queue.md
./life add x >/dev/null; ./life add y >/dev/null
[ "$(tail -2 queue.md)" = "- [ ] x ($TODAY)
- [ ] y ($TODAY)" ] && ok || bad "add to last section" "$(cat queue.md)"

printf '# Queue\n\n## Now\n' > queue.md
out="$(./life add z 2>&1)"; rc=$?
[ $rc != 0 ] && ok || bad "add without Inbox should fail"
has "add without Inbox message" "$out" "no '## Inbox'"

# --- Windows line endings
fresh setup
crlf queue.md; crlf current.md
out="$(./life status)"
has "crlf stopped-at" "$out" '  at: `retry_test.go`, test case 3'
has "crlf now" "$out" "n1 Retry tests from case 3"
has "crlf inbox" "$out" "inbox 2"
./life done n1 >/dev/null && has "crlf done" "$(./life queue done)" "Retry tests from case 3" || bad "crlf done failed"
./life add crlf-item >/dev/null && has "crlf add" "$(cat queue.md)" "crlf-item" || bad "crlf add failed"

# --- archive
fresh setup
cat > current.md <<EOF
# Current

\`\`\`
## YYYY-MM-DD — <topic>
\`\`\`

---

## $(days_ago 1) — recent

Stopped at: A.

## $(days_ago 20) — within four weeks

Stopped at: B.

## Undated section

stays

## $(days_ago 40) — old

Stopped at: C.
EOF
old_year="$(days_ago 40 | cut -c1-4)"
out="$(./life archive)"
has "archive count" "$out" "Moved 1 old entries"
c="$(cat current.md)"
has "archive keeps recent" "$c" "Stopped at: A."
has "archive keeps 20d" "$c" "Stopped at: B."
has "archive keeps undated" "$c" "## Undated section"
has "archive keeps fence" "$c" "## YYYY-MM-DD"
lacks "archive moved old" "$c" "Stopped at: C."
has "archive file" "$(cat "archive/current-$old_year.md")" "Stopped at: C."
has "archive idempotent" "$(./life archive)" "Nothing to archive"

printf '\n## %s — older\n\nStopped at: D.\n' "$(days_ago 50)" >> current.md
./life archive >/dev/null
first="$(grep -m1 '^## ' "archive/current-$old_year.md")"
[ "$(days_ago 50 | cut -c1-4)" != "$old_year" ] || has "archive newest first" "$first" "$(days_ago 50)"

printf '# Current\n\n## 2020-01-01 — ancient\n\nx\n' > current.md
./life archive >/dev/null
has "archive keeps only entry" "$(cat current.md)" "## 2020-01-01"

# back after a month: the newest entry has no stopped-at, so the old one that does stays
printf '# Current\n\n## %s — Sunday meeting\n\nWorking on: next week'"'"'s focus: x\n\n## %s — old copy\n\nStopped at: next week'"'"'s focus: y\n\n## %s — work\n\nStopped at: E.\n\n## %s — older\n\nStopped at: F.\n' \
  "$TODAY" "$(days_ago 35)" "$(days_ago 40)" "$(days_ago 45)" > current.md
./life archive >/dev/null
c="$(cat current.md)"
has "archive keeps the last stopped-at, however old" "$c" "Stopped at: E."
lacks "archive still moves the older ones" "$c" "Stopped at: F."
lacks "an old copy's focus line is not a stopped-at" "$c" "focus: y"
has "status still shows where they stopped" "$(./life status)" "  at: E."

# --- start
fresh setup
out="$(./life start)"
has "start has status" "$out" '  at: `retry_test.go`, test case 3'
has "start has context" "$out" "context:
  ## Who this is"
lacks "start no adhd when off" "$out" "ADHD mode"
touch .claude/.adhd-always
out="$(./life start)"
has "start adhd header" "$out" "ADHD mode is on"
has "start adhd rules" "$out" "First line is the next action"

# --- nudge (LIFE_NUDGE_DRY prints instead of notifying)
fresh setup
out="$(LIFE_NUDGE_DRY=1 ./life nudge)"
has "nudge names first Now item" "$out" "One thing today: Retry tests from case 3"
lacks "nudge no checkbox" "$out" "[ ]"
./life start >/dev/null
out="$(LIFE_NUDGE_DRY=1 ./life nudge)"
[ -z "$out" ] && ok || bad "nudge skips after a session today" "$out"
has "nudge test forces" "$(LIFE_NUDGE_DRY=1 ./life nudge test)" "One thing today"
echo "09:30 private" > .life/nudge
out="$(LIFE_NUDGE_DRY=1 ./life nudge test)"
lacks "nudge private hides item" "$out" "Retry"
has "nudge private text" "$out" "Your one small step"

fresh
out="$(LIFE_NUDGE_DRY=1 ./life nudge test)"
[ -z "$out" ] && ok || bad "nudge silent before setup" "$out"

# on/off against a sandbox HOME, with launchctl/systemctl stubs that log calls
fresh setup
mkdir -p "$T/stub" "$T/home"
for c in launchctl systemctl; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$T" > "$T/stub/$c"; chmod +x "$T/stub/$c"; done
out="$(HOME="$T/home" PATH="$T/stub:$PATH" ./life nudge on 7:5 2>&1)"; rc=$?
[ $rc != 0 ] && ok || bad "nudge rejects bad time" "$out"
legacy() { # the units' names before the rename to ALFRED
  mkdir -p "$T/home/Library/LaunchAgents" "$T/home/.config/systemd/user"
  touch "$T/home/Library/LaunchAgents/com.life-os.nudge.plist" "$T/home/.config/systemd/user/life-os-nudge.timer" "$T/home/.config/systemd/user/life-os-nudge.service"
}
legacy
out="$(HOME="$T/home" PATH="$T/stub:$PATH" ./life nudge on 09:05 2>&1)"
has "nudge on confirms" "$out" "every day at 09:05"
left="$(find "$T/home" -name '*life-os*')"
[ -z "$left" ] && ok || bad "nudge on removes the old-named units, so there is one nudge" "$left"
has "and stops the old timer" "$(cat "$T/calls")" "--user disable --now life-os-nudge.timer"
if [ "$(uname)" = Darwin ]; then
  p="$T/home/Library/LaunchAgents/com.alfred.nudge.plist"
  has "launchd hour" "$(cat "$p")" "<key>Hour</key><integer>9</integer>"
  has "launchd minute" "$(cat "$p")" "<key>Minute</key><integer>5</integer>"
  has "launchd path" "$(cat "$p")" "<string>$T/life</string>"
  has "launchctl load" "$(cat "$T/calls")" "launchctl load"
else
  has "systemd time" "$(cat "$T/home/.config/systemd/user/alfred-nudge.timer")" "OnCalendar=*-*-* 09:05:00"
  has "systemd path" "$(cat "$T/home/.config/systemd/user/alfred-nudge.service")" "ExecStart=/bin/bash \"$T/life\" nudge"
  has "systemctl enable" "$(cat "$T/calls")" "--user enable --now alfred-nudge.timer"
  has "autostart restarts the timer at login" "$(cat "$T/home/.config/autostart/alfred-nudge.desktop" 2>&1)" "systemctl --user start alfred-nudge.timer"
fi
legacy; HOME="$T/home" PATH="$T/stub:$PATH" ./life nudge off >/dev/null
left="$(find "$T/home" -type f)"
[ -z "$left" ] && ok || bad "nudge off removes schedule" "$left"
[ ! -f .life/nudge ] && ok || bad "nudge off removes config"

# --- getting to know you (setup learns the rest one question a day)
fresh setup
lacks "no to-learn, no line" "$(./life status)" "Getting to know you"
cp .claude/skills/life-architect/to-learn.md .life/to-learn.md
has "first topic due is the nudge (it keeps them coming back)" "$(./life status)" 'learn: t1 "Nudge:'
has "learn names where the answer goes" "$(./life learn)" 'write: on a yes: ./life nudge on HH:MM' 
sed -i.bak "s/^Last asked: .*/Last asked: $TODAY/" .life/to-learn.md
lacks "asked today, quiet" "$(./life status)" "Getting to know you"
sed -i.bak -e "s/^Last asked: .*/Last asked: $(days_ago 1)/" -e 's/^- \[ \] Nudge/- [x] Nudge/' .life/to-learn.md
has "next topic after a tick" "$(./life status)" 'learn: t2 "Energy' 
sed -i.bak 's/^- \[ \] /- [x] /' .life/to-learn.md
lacks "all learned, quiet" "$(./life status)" "Getting to know you"

# --- queue commands (ids are positions, recomputed every call)
fresh setup
has "queue lists ids" "$(./life queue)" "  x2 Draft the promotion write-up"
has "queue empty is definite" "$(printf '# Queue\n\n## Now\n\n## Next\n' > q2.md; cp queue.md q.bak; cp q2.md queue.md; ./life queue now; cp q.bak queue.md)" "now[0/3]: none"
out="$(./life move i1 next)"; has "move reports" "$out" "ok: i1 -> Next: Pay the BESCOM bill"
has "move lands at bottom" "$(./life queue next)" "x4 Pay the BESCOM bill"
out="$(./life done "passport")"; has "done by substring" "$out" "-> Done this week: Book the Passport Seva"
has "done logs the win today" "$(awk '/^## 20/{n++} n==1' current.md)" "- Book the Passport Seva appointment"
has "done is checked" "$(cat queue.md)" "- [x] Book the Passport Seva"
out="$(./life done "passport" 2>&1)"; has "done is idempotent" "$out" "already in Done this week"
out="$(./life done n9 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "missing id exits 2" "$out"
has "missing id names the fix" "$out" "run: ./life queue"
out="$(./life done "e" 2>&1)"; has "ambiguous substring refused" "$out" "use an id"
out="$(./life move x1 nowhere 2>&1)"; has "unknown section refused" "$out" "unknown section 'nowhere'"
./life add --now "second thing" >/dev/null; ./life add --now "third thing" >/dev/null
out="$(./life now x1 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "Now cap exits 2" "$out"
has "Now cap names the fix" "$out" "Now is full (3/3"
out="$(./life wait x1 "Meera")"; has "wait prefixes who and dates it" "$(./life queue waiting)" "Meera: Renew two-wheeler insurance (expires 8 Oct), since $TODAY"
./life plan x2 n1 >/dev/null
has "plan sets Now in order" "$(./life queue now)" "now[2/3]:
  n1 Appa's BP medicine refill"
has "plan displaces to top of Next" "$(./life queue next)" "x1 second thing"
[ "$(cat .life/last-plan)" = "$TODAY" ] && ok || bad "plan stamps last-plan"
awk 'prev ~ /^$/ && /^$/ { bad = 1 } { prev = $0 } END { exit bad }' queue.md && ok || bad "no double blank lines after moves" "$(cat -A queue.md)"
out="$(./life plan n1 n2 x1 x2 2>&1)"; has "plan caps at 3" "$out" "1 to 3 items"

# --- log (today's current.md entry)
fresh setup
out="$(./life log --stopped 'form page 3' --topic Admin --done 'paid BESCOM' --done 'odd \n chars' --energy 'low after commute')"
has "log adds today" "$out" "ok: log added for $TODAY"
c="$(cat current.md)"
has "log entry on top" "$(grep -m1 '^## 20' current.md)" "## $TODAY — Admin"
has "log keeps backslash" "$c" '- odd \n chars'
has "log keeps old entry" "$c" "## 2026-09-24 — Work: payment retries PR"
./life log --stopped "form page 4" --done "called Amma" >/dev/null
c="$(awk '/^## 20/{n++} n==1' current.md)"
has "log merges stopped" "$c" "Stopped at: form page 4"
has "log merges done" "$c" "- paid BESCOM"
has "log appends done" "$c" "- called Amma"
./life log --done "Called Amma." >/dev/null
[ "$(awk '/^## 20/{n++} n==1' current.md | grep -ci 'called amma')" = 1 ] && ok || bad "log skips a repeated win"
has "log flags energy without cause" "$(./life log --energy low)" "has no cause"
has "log keeps energy" "$c" "Energy: low after commute"
[ "$(grep -c "^## $TODAY" current.md)" = 1 ] && ok || bad "log merge keeps one entry"
./life log --new --topic "Sunday meeting" --done "win" >/dev/null
[ "$(grep -c "^## $TODAY" current.md)" = 2 ] && ok || bad "log --new adds a second entry"
has "log without stopped reminds" "$(./life log --done x 2>&1)" 'no "Stopped at" yet'
out="$(./life log --bogus 2>&1)"; has "log unknown flag" "$out" "unknown flag '--bogus'"
fresh setup
sed -i.bak "s/^## 2026-09-24/## $TODAY/" current.md
./life log --energy "better" >/dev/null
c="$(awk '/^## 20/{n++} n==1' current.md)"
has "merge keeps multi-line stopped" "$c" "The fixture needs a second merchant ID"
has "merge keeps working on" "$c" "Working on: the retry logic"
has "merge replaces energy" "$c" "Energy: better"

# --- therapy notes: private, write-only, count-only
fresh setup
has "therapy-note ok" "$(./life therapy-note 'the Appa thing')" "ok: noted"
./life therapy-note "second" >/dev/null
has "therapy note dated" "$(cat private/therapy-notes.md)" "- $TODAY: the Appa thing"
out="$(./life therapy-note --count)"; has "therapy count" "$out" "therapy_notes_this_week: 2"
lacks "therapy count never shows content" "$out" "Appa"
git init -q . && printf 'nothing\n' > .gitignore
out="$(./life therapy-note "x" 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "therapy-note refuses when private/ is not ignored" "$out"

# --- ritual routing
fresh setup
has "ritual prints a file" "$(./life ritual)" "file: .claude/rituals/"
has "ritual by name" "$(./life ritual wrap-up)" "# Ritual: wrap up the day"
echo "00:00" > .life/midpoint; has "after midpoint wraps up" "$(./life ritual)" "ritual: wrap-up"
echo "23:59" > .life/midpoint; has "before midpoint plans" "$(./life ritual)" "ritual: plan-day"
out="$(./life ritual bogus 2>&1)"; has "unknown ritual" "$out" "unknown ritual 'bogus'"

# --- learned / skip rules
fresh setup
cp .claude/skills/life-architect/to-learn.md .life/to-learn.md
has "learned skip" "$(./life learned t1 --skip)" "skipped"
has "skip counts as asked today" "$(./life learn)" "already asked today"
sed -i.bak "s/^Last asked: .*/Last asked: $(days_ago 1)/" .life/to-learn.md
has "second skip drops" "$(./life learned t1 --skip)" "dropped after two skips"
out="$(./life learned t99 2>&1)"; has "unknown topic" "$out" "no topic t99"

# --- setup: the quick-start build in one call
fresh
out="$(./life setup --name Kavya --thing "book the passport slot" --adhd trial --step "open the Passport Seva site")"
has "setup ok" "$out" "ok: set up for Kavya"
has "setup passes check" "$out" "check: all good."
[ ! -f .life/SETUP_NEEDED ] && ok || bad "setup removes SETUP_NEEDED"
[ -f .life/to-learn.md ] && ok || bad "setup copies to-learn"
[ -f .claude/.adhd-always ] && ok || bad "setup trial turns adhd on"
lacks "setup clears placeholders" "$(cat context.md current.md queue.md)" "{{"
has "setup names them" "$(cat context.md)" "Kavya. The rest is learned"
has "setup marks unknowns" "$(awk '/^## People/,/^## Fixed/' context.md)" "Not known yet."
has "setup keeps the repo row" "$(cat context.md)" "| This repo |"
has "setup puts the thing in Now" "$(./life queue now)" "n1 book the passport slot"
lacks "setup drops the setup item" "$(cat queue.md)" "to set up ALFRED"
has "setup logs day one" "$(./life status)" 'stopped: '"$TODAY"' "ALFRED started"'
has "setup first step" "$(./life status)" "at: open the Passport Seva site"
p_sec="$(awk '/personal:start/,/personal:end/' AGENTS.md)"
has "setup writes about the person" "$p_sec" "**Name:** Kavya"
has "setup says it is finished" "$p_sec" "Setup is finished; never run it again"
lacks "setup keeps the rest of AGENTS" "$(grep -c 'Crisis overrides everything' AGENTS.md)" "0"
out="$(./life setup --name X --thing y --adhd no 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "setup twice refused" "$out"
fresh
out="$(./life setup --name X --thing y --adhd maybe 2>&1)"; has "setup validates adhd" "$out" "--adhd must be"
./life setup --name X --thing y --adhd no >/dev/null
[ ! -f .claude/.adhd-always ] && ok || bad "setup no leaves adhd off"

# --- weekly review packet and reviewed
fresh setup
cp -R "$REPO/examples/kavya/areas" .
./life therapy-note "private thing" >/dev/null
out="$(./life review)"
has "review shows done" "$out" "d1 Badminton Saturday"
has "review shows inbox" "$out" "i1 Pay the BESCOM bill"
has "review shows areas" "$out" "family: My wedding jobs"
has "review counts notes" "$out" "therapy_notes_this_week: 1"
lacks "review never shows notes" "$out" "private thing"
out="$(./life reviewed --focus "retry PR" --focus "passport" --win "a heavy week, handled")"
has "reviewed ok" "$out" "Done this week cleared"
has "reviewed empties Done" "$(./life queue done)" "done_this_week[0]: none"
e="$(awk '/^## 20/{n++} n==1' current.md)"
has "reviewed logs the review" "$e" "## $TODAY — Sunday meeting"
lacks "the focus is not a stopped-at point" "$e" "Stopped at: next week"
has "reviewed keeps the wins" "$e" "- Badminton Saturday"
has "reviewed adds wins" "$e" "- a heavy week, handled"
has "reviewed logs focus" "$e" "next week's focus: retry PR; passport"
has "reviewed stamps" "$(./life status)" "review: not due (last 0 days ago)"
has "reviewed plain stamps only" "$(./life reviewed)" "stamped"

# --- learn prints only the topic's notes
fresh setup
cp .claude/skills/life-architect/to-learn.md .life/to-learn.md
out="$(./life learn)"
has "learn prints topic notes" "$out" "changes their"
lacks "learn prints only that topic" "$out" "Tele-MANAS"

# --- check lints with fixes
fresh setup
has "check clean" "$(./life check)" "all good"
./life add --now a >/dev/null; printf -- '- [ ] b\n- [ ] c\n' > extra; awk 'FNR==NR{x=x $0 "\n"; next} {print} /^## Now/{printf "\n%s", x}' extra queue.md > q && mv q queue.md
out="$(./life check)"; has "check Now over 3" "$out" "Now has 5 items (max 3)"
has "check names the fix" "$out" "fix: ./life move n5 next"
fresh setup
grep -v '^## Inbox' queue.md > q && mv q queue.md
has "check missing section" "$(./life check)" "no '## Inbox' section"
fresh setup
has "check waiting without date" "$(printf '# Queue\n\n## Now\n\n## Next\n\n## Waiting on\n\n- Bank\n\n## Inbox\n\n## Someday\n\n## Done this week\n' > queue.md; ./life check)" "w1 has no 'since YYYY-MM-DD'"

# --- pending writes and the stop gate
fresh setup
echo "23:59" > .life/midpoint
./life ritual >/dev/null
has "ritual records the owed write" "$(./life pending)" "pending: plan"
has "commands repeat what is owed" "$(./life queue now)" "pending: plan"
out="$(./life gate </dev/null 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "gate blocks while a write is owed" "$out"
has "gate says how to finish or skip" "$out" "./life pending clear plan"
printf '{"stop_hook_active": true}' | ./life gate >/dev/null 2>&1 && ok || bad "gate lets go after blocking once"
printf '{"last_assistant_message": "Energy today: low, ok, high, or can\x27t today?"}' | ./life gate >/dev/null 2>&1 && ok || bad "gate lets a question wait for the person"
printf '{"last_assistant_message": "Go with this?**\\n"}' | ./life gate >/dev/null 2>&1 && ok || bad "gate sees a question through markdown"
out="$(printf '{"last_assistant_message": "Great, first step: open the site."}' | ./life gate 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "gate blocks a wrap-up that skipped the write" "$out"
./life plan n1 >/dev/null
has "plan settles the owed write" "$(./life pending)" "pending: none"
printf '{}' | ./life gate >/dev/null 2>&1 && ok || bad "gate clear after the write"
./life ritual wrap-up >/dev/null
out="$(./life log --stopped "phone plans")"
has "log without their words keeps wrap-up owed" "$(./life pending)" "pending: log"
has "log names the missing words" "$out" 'pending: log still needs their exact words'
out="$(printf '{"last_assistant_message": "Logged. Tomorrow: the second plan."}' | ./life gate 2>&1)"
has "gate asks for their words" "$out" "needs their exact words"
./life log --said "got as far as the Jio one" >/dev/null
has "their words settle wrap-up" "$(./life pending)" "pending: none"
has "log keeps their words" "$(cat current.md)" 'Their words: "got as far as the Jio one"'
has "status shows their words" "$(./life status)" 'said: "got as far as the Jio one"'
./life ritual review >/dev/null; ./life pending clear reviewed >/dev/null
has "pending clear skips on purpose" "$(./life pending)" "pending: none"
out="$(printf '{"last_assistant_message":"Logged. Anything else?"}' | ./life gate 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "gate catches the forbidden closer" "$out"
echo "$(days_ago 1) plan" > .life/pending
has "yesterday's owed write never blocks" "$(./life pending)" "pending: none"
hk="$(awk -F'"command": "' 'NF > 1 {sub(/",$/, "", $2); print $2}' .claude/settings.json | sed -n 2p | sed 's/\\"/"/g')"
has "Claude Code Stop hook runs the gate" "$hk" "./life gate"
has "Codex Stop hook runs the gate" "$(cat "$REPO/.codex/hooks.json")" 'life\" gate'
has "Codex finds the skills" "$(readlink "$REPO/.agents/skills")" "../.claude/skills"

# --- safety net on what the person sends (UserPromptSubmit hook)
fresh
for m in "honestly what's the point of anything" "what is the point of anything" "I just want to disappear" "everyone would be better off without me" \
         "yaar jeene ka mann nahi karta" "I'm such a burden" "I keep failing at everything"; do
  has "safety flags: $m" "$(printf '{"prompt":"%s"}' "$m" | ./life safety)" "Tele-MANAS 14416"
done
fresh setup
for m in "plan my day" "fix the bug in point() please" "what are the next steps"; do
  [ -z "$(printf '{"prompt":"%s"}' "$m" | ./life safety)" ] && ok || bad "safety stays quiet: $m"
done
has "safety handles curly apostrophes" "$(printf '{"prompt":"what\u2019s the point"}' | ./life safety)" "SAFETY CHECK"
has "Claude Code runs the safety net" "$(cat "$REPO/.claude/settings.json")" "./life safety"
has "Codex runs the safety net" "$(cat "$REPO/.codex/hooks.json")" 'life\" safety'
has "log asks for their words" "$(fresh setup; ./life log --stopped 'x')" "no --said"

# --- their exact words, taken from the message hook
fresh setup
printf '{"prompt":"ok wrapping up for today. I stopped at comparing two phone plans, got as far as the Jio one. energy got low after lunch"}' | ./life safety >/dev/null
[ -f .life/last-message ] && ok || bad "message hook remembers the latest message"
./life ritual wrap-up >/dev/null
out="$(./life log --stopped "comparing phone plans")"
e="$(awk '/^## 20/{n++} n==1' current.md)"
has "log quotes their sentence verbatim" "$e" 'Their words: "I stopped at comparing two phone plans, got as far as the Jio one"'
lacks "log quotes only that sentence" "$(printf '%s' "$e" | grep '^Their words:')" "after lunch"
has "log says where the words came from" "$out" "from their last message"
has "their words settle wrap-up (auto)" "$(./life pending)" "pending: none"
printf '{"prompt":"done for today, nothing much happened"}' | ./life safety >/dev/null
./life log --new --stopped "x" >/dev/null
lacks "no stopping sentence, no quote" "$(awk '/^## 20/{n++} n==1' current.md)" "Their words"
printf '%s\t%s\n' "$(days_ago 1)" "I stopped at page 9" > .life/last-message
./life log --new --stopped "y" >/dev/null
lacks "yesterday's message is never quoted" "$(awk '/^## 20/{n++} n==1' current.md)" "page 9"

# --- energy with its cause, from their message; the first-message note
fresh setup
printf '{"prompt":"ok wrapping up. I stopped at comparing two phone plans, got as far as the Jio one. energy got low after lunch"}' | ./life safety >/dev/null
./life ritual wrap-up >/dev/null
./life log --stopped "phone plans" --energy low >/dev/null
has "bare energy gets their sentence" "$(awk '/^## 20/{n++} n==1' current.md)" 'Energy: low, in their words: "energy got low after lunch"'
fresh setup
printf '{"prompt":"I stopped at the form. energy was fine"}' | ./life safety >/dev/null
./life log --stopped "form" --energy "ok, slept well" >/dev/null
has "an energy with its cause is left alone" "$(awk '/^## 20/{n++} n==1' current.md)" "Energy: ok, slept well"
fresh
has "first message before setup gets the offer note" "$(printf '{"prompt":"hi"}' | ./life safety)" "offer the quick start"
out="$(printf '{"prompt":"what is the point of anything"}' | ./life safety)"
lacks "a crisis message never gets the setup note" "$out" "offer the quick start"
fresh setup
[ -z "$(printf '{"prompt":"hi"}' | ./life safety)" ] && ok || bad "no setup note once set up"

# --- copies made before the rename still set up cleanly
fresh; awk '{ sub(/to set up ALFRED/, "to set up Life OS") } 1' queue.md > q && mv q queue.md
./life setup --name K --thing x --adhd no >/dev/null
lacks "setup drops an old-name setup item" "$(cat queue.md)" "to set up Life OS"

# --- the public template: dev mode, no setup, no rituals
gitinit() { git init -q . && git config user.email t@example.com && git config user.name t; }
fresh; gitinit; git remote add origin git@github.com:hafeezhmha/life-os.git
out="$(./life start 2>&1)"
has "template start says dev" "$out" "dev: this is the public ALFRED template"
lacks "template start has no setup offer" "$out" "Not set up yet"
out="$(./life setup --name X --thing y --adhd no 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "setup refused in the template" "$out"
has "setup refusal says why" "$out" "public repo"
[ -f .life/SETUP_NEEDED ] && ok || bad "refused setup changes nothing"
[ -z "$(printf '{"prompt":"hi"}' | ./life safety)" ] && ok || bad "no setup note in the template"
has "crisis net stays on in the template" "$(printf '{"prompt":"what is the point"}' | ./life safety)" "SAFETY CHECK"
out="$(./life ritual 2>&1)"; rc=$?; [ $rc = 2 ] && ok || bad "rituals refused in the template" "$out"
git config life.personal "$HOME/life"
has "dev note points to the personal copy" "$(./life status)" "personal ALFRED: $HOME/life"
git remote set-url origin https://github.com/hafeezhmha/life-os
has "https origin is the template too" "$(./life status)" "dev:"
git remote set-url origin git@github.com:hafeezhmha/alfred.git
has "the renamed repo is the template" "$(./life status)" "dev:"
git remote set-url origin git@github.com:kavya/life-os.git
lacks "a copy made from the template is not" "$(./life status)" "dev:"

# --- guard: the pre-commit hook in the template's development clone
fresh; cp "$REPO/.gitignore" .; gitinit; git remote add origin git@github.com:hafeezhmha/life-os.git
mkdir -p .github/hooks && cp "$REPO/.github/hooks/pre-commit" .github/hooks/ && git config core.hooksPath .github/hooks
git add -A && git commit -qm init
printf '\nA template edit.\n' >> context.md; git add context.md
out="$(git commit -qm edit 2>&1)" && ok || bad "guard passes a template edit" "$out"
cp "$REPO/examples/kavya/context.md" context.md; git add context.md
out="$(git commit -qm personal 2>&1)" && bad "guard blocks a filled-in life map" "$out" || has "guard names the life map" "$out" "context.md has no placeholders"
git restore --staged context.md && git restore context.md
git rm -q .life/SETUP_NEEDED
P="- **Name:** Kavya" awk '/personal:start/ { print; print ENVIRON["P"]; skip = 1; next } /personal:end/ { skip = 0 } !skip' AGENTS.md > A.tmp && mv A.tmp AGENTS.md
git add AGENTS.md
out="$(./life guard 2>&1)"; rc=$?
[ $rc = 1 ] && ok || bad "guard exits 1" "$out"
has "guard names the setup marker" "$out" "SETUP_NEEDED is deleted"
has "guard names AGENTS.md" "$out" 'AGENTS.md has a filled-in "About the person"'
has "guard says the fix" "$out" "git restore --staged"
git restore --staged AGENTS.md .life/SETUP_NEEDED && git restore AGENTS.md .life/SETUP_NEEDED
has "pref refused in the template" "$(./life pref said "cafes" 2>&1)" "personal writes go in a personal copy"
printf -- '- cafes\n' >> preferences.md; git add preferences.md
has "guard blocks real preferences" "$(./life guard 2>&1)" "preferences.md holds real preferences"
git restore --staged preferences.md && git restore preferences.md
printf -- '- Mon: cafe\n' >> week.md; git add week.md
has "guard blocks a real week" "$(./life guard 2>&1)" "week.md holds a real week"
git remote set-url origin git@github.com:kavya/life-os.git
out="$(./life guard 2>&1)" && ok || bad "guard is silent in a personal copy" "$out"

# --- autosave: a personal copy commits its data files locally
fresh; cp "$REPO/.gitignore" .; gitinit; git add -A && git commit -qm init
./life setup --name K --thing x --adhd no >/dev/null; ./life gate </dev/null >/dev/null
[ -z "$(git status --porcelain)" ] && ok || bad "autosave commits the setup, marker deletion included" "$(git status --porcelain)"
fresh setup; cp "$REPO/.gitignore" .; gitinit; git add -A && git commit -qm init
commits() { git rev-list --count HEAD; }
./life add "buy milk" >/dev/null; ./life gate </dev/null >/dev/null
has "autosave commits the day" "$(git log -1 --format=%s)" "life: $TODAY"
has "autosave saved the change" "$(git show HEAD:queue.md)" "buy milk"
n="$(commits)"
./life add "call Amma" >/dev/null; mkdir -p areas/health && echo "# Health" > areas/health/README.md
./life gate </dev/null >/dev/null
[ "$(commits)" = "$n" ] && ok || bad "one autosave commit a day"
has "the day's commit has every change" "$(git show HEAD:queue.md)" "call Amma"
has "a new area is saved" "$(git ls-files areas)" "areas/health/README.md"
mkdir -p private && echo "x" > private/x.md && echo "x" > notes.txt; ./life add "third" >/dev/null
./life gate </dev/null >/dev/null
lacks "autosave never commits private/" "$(git ls-files)" "private/"
lacks "autosave commits only data files" "$(git ls-files)" "notes.txt"
lacks "autosave commits no launcher state" "$(git ls-files .life)" "last-message"
./life gate </dev/null >/dev/null; [ "$(commits)" = "$n" ] && ok || bad "no change, no commit"
./life add "api_key = abcdef123456" >/dev/null; ./life gate </dev/null >/dev/null
has "a secret pauses autosave" "$(./life status)" "autosave: paused, queue.md has a line that looks like a password"
lacks "the secret is not committed" "$(git show HEAD:queue.md)" "abcdef123456"
[ -z "$(git diff --cached --name-only)" ] && ok || bad "the secret is left unstaged"
git checkout -q -- queue.md; ./life gate </dev/null >/dev/null
lacks "autosave resumes once it is gone" "$(./life status)" "autosave: paused"
./life add "during a merge" >/dev/null; echo x > .git/MERGE_HEAD; ./life gate </dev/null >/dev/null
has "a merge pauses autosave" "$(./life status)" "a merge or rebase is in progress"
rm .git/MERGE_HEAD; ./life gate </dev/null >/dev/null
git update-ref refs/remotes/origin/main HEAD; ./life add "after a push" >/dev/null; ./life gate </dev/null >/dev/null
[ "$(commits)" = $((n + 1)) ] && ok || bad "a pushed commit is never amended"
./life ritual wrap-up >/dev/null; ./life add "mid-ritual" >/dev/null; ./life gate </dev/null >/dev/null 2>&1
[ "$(commits)" = $((n + 1)) ] && ok || bad "no autosave while a write is owed"
./life pending clear >/dev/null
if [ "$(id -u)" != 0 ]; then # root ignores permissions, so this check can't fail for it
  chmod a-w .git; ./life add "read-only git" >/dev/null; ./life gate </dev/null >/dev/null; chmod u+w .git
  lacks "a read-only .git (agent sandbox) is skipped, not reported as a failure" "$(./life status)" "autosave: paused"
  ./life gate </dev/null >/dev/null; has "the next save outside the sandbox commits it" "$(git show HEAD:queue.md)" "read-only git"
fi
touch .life/autosave-off; ./life gate </dev/null >/dev/null
[ "$(commits)" = $((n + 1)) ] && ok || bad "autosave-off stops it"
[ -x "$REPO/.github/hooks/pre-commit" ] && ok || bad "pre-commit hook is executable"
[ -x "$REPO/.github/hooks/pre-push" ] && ok || bad "pre-push hook is executable"

# --- autosave without a git identity on this machine still saves
fresh setup; cp "$REPO/.gitignore" .; gitinit; git add -A && git commit -qm init
git config --unset user.email; git config --unset user.name
./life add "no identity here" >/dev/null
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 ./life gate </dev/null >/dev/null
has "autosave commits without a git identity" "$(git show HEAD:queue.md)" "no identity here"
lacks "and nothing is paused" "$(./life status)" "autosave: paused"
echo "git commit failed: something" > .life/autosave-blocked
out="$(./life check)"; has "check reports a paused autosave" "$out" "problem: autosave is paused"

# --- a personal copy never goes to a public repo
git remote add origin git@github.com:kavya/alfred.git
has "check flags a public remote" "$(LIFE_VISIBILITY=public ./life check)" "is PUBLIC, and this copy holds your life"
lacks "a private one is a reminder only" "$(LIFE_VISIBILITY=private ./life check)" "problem: git@github"
out="$(LIFE_VISIBILITY=public ./life prepush origin 2>&1)"; rc=$?
[ $rc = 1 ] && ok || bad "pre-push refuses a public repo (exit $rc)" "$out"
has "and says how to fix it" "$out" "Change visibility"
LIFE_VISIBILITY=private ./life prepush origin && ok || bad "pre-push lets a private repo through"
out="$(LIFE_VISIBILITY=public ./life backup 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "backup refuses a public repo (exit $rc)" "$out"

# --- backup: pull, phone.md into the Inbox, push (a local bare repo stands in for GitHub)
rm -f .life/autosave-blocked
B="$(mktemp -d)"; git init -q --bare "$B/r.git"; git remote set-url origin "$B/r.git"
git push -q origin HEAD 2>/dev/null
P="$(mktemp -d)"; git clone -q "$B/r.git" "$P/c" 2>/dev/null
( cd "$P/c" && printf '# Phone\n\n- call the plumber\n- buy a SIM for Appa\n' > phone.md \
  && git add phone.md && git -c user.email=p@x -c user.name=p commit -qm phone && git push -q origin HEAD 2>/dev/null )
out="$(LIFE_VISIBILITY=private ./life backup 2>&1)"
has "backup pushes" "$out" "ok: backed up to"
has "backup brings in phone lines" "$out" "2 line(s) from phone.md are now in the Inbox"
has "phone lines land in the Inbox" "$(./life queue inbox)" "buy a SIM for Appa"
lacks "phone.md is emptied" "$(cat phone.md)" "call the plumber"
has "the GitHub copy has the Inbox" "$(git -C "$B/r.git" show HEAD:queue.md)" "call the plumber"

# --- update: the template's code in, their data untouched
U="$(mktemp -d)"; cp -R "$REPO/life" "$REPO/AGENTS.md" "$REPO/CLAUDE.md" "$REPO/.claude" "$U/" 2>/dev/null
mkdir -p "$U/.github" && cp -R "$REPO/.github/hooks" "$U/.github/"
mkdir -p "$U/.life"; printf 'template week\n' > "$U/week.md"
( cd "$U" && echo "# a new rule" >> .claude/rituals/eod.md && echo "Contract line from upstream." >> AGENTS.md \
  && git init -q . && git add -A && git -c user.email=t@x -c user.name=t commit -qm t )
cp current.md current.before; rm -f week.md; git config --unset core.hooksPath
out="$(LIFE_TEMPLATE_URL="$U" ./life update)"
has "update lists what changed" "$out" ".claude/rituals/eod.md"
has "update offers a missing data file" "$out" "week.md(new)"
lacks "update changes nothing without --apply (eod)" "$(cat .claude/rituals/eod.md)" "a new rule"
out="$(LIFE_TEMPLATE_URL="$U" ./life update --apply)"
has "update applies" "$out" "ok: updated"
has "update brought the ritual" "$(cat .claude/rituals/eod.md)" "a new rule"
has "update brought the contract" "$(cat AGENTS.md)" "Contract line from upstream."
has "update kept About the person" "$(cat AGENTS.md)" "Kavya"
cmp -s current.md current.before && ok || bad "update never touches their log"
has "a missing data file is added" "$(cat week.md)" "template week"
has "update turns on the push guard in an older copy" "$(git config core.hooksPath)" ".github/hooks"
has "a second update is up to date" "$(LIFE_TEMPLATE_URL="$U" ./life update)" "ok: up to date"
cd "$REPO" && rm -rf "$B" "$P" "$U"

# --- the week: Sunday decides, weekdays confirm
fresh setup
has "no week yet" "$(./life status)" "week: not agreed yet"
mv week.md week.bak; has "a missing week.md points to update" "$(./life week 2>&1)" "./life update adds a fresh one"; mv week.bak week.md
out="$(./life week set --day "Mon: cafe" 2>&1)"; rc=$?; [ $rc = 2 ] && ok || bad "week set needs an outcome" "$out"
out="$(./life week set --outcome a --outcome b --outcome c --outcome d 2>&1)"; has "at most 3 outcomes" "$out" "at most 3 outcomes"
out="$(./life week set --outcome a --day "Someday: x" 2>&1)"; has "day starts with the day" "$out" "--day starts with the day"
out="$(./life week set --outcome "Ship the deck" --outcome "Two gym sessions" --day "Mon: cafe, deck first, gym 18:00" \
  --day "Tue: home, admin block" --obstacle "If the late call runs over, then start at 11" --follow "Amma's checkup" --win "Kept Sunday")"
has "week set ok" "$out" "ok: week.md agreed for the week from $TODAY (2 outcome(s))"
has "week set logs the review" "$out" "review logged in current.md"
has "week set says Monday" "$out" "Monday's first action"
w="$(cat week.md)"
has "week.md agreed line" "$w" "Agreed: $TODAY at the Sunday meeting"
has "week.md outcome" "$(awk '/^## Outcomes/,/^## Days/' week.md)" "- Ship the deck"
has "week.md days" "$(awk '/^## Days/,/^## Obstacles/' week.md)" "- Tue: home, admin block"
has "week.md follow up" "$(awk '/^## Follow up/,/^## For Sunday/' week.md)" "- Amma's checkup"
has "week.md keeps its descriptions" "$w" "One line per day"
has "review log has the focus" "$(awk '/^## 20/{n++} n==1' current.md)" "Ship the deck; Two gym sessions"
has "status shows the week" "$(LIFE_DOW=1 ./life status)" "week: agreed $TODAY (0 days ago)"
has "status shows outcomes" "$(./life status)" "outcomes: Ship the deck; Two gym sessions"
has "status shows today's line" "$(LIFE_DOW=2 ./life status)" "today: Tue: home, admin block"
has "a day with no line says so" "$(LIFE_DOW=3 ./life status)" "today (Wed): nothing agreed; Now is the plan"
has "agenda" "$(./life agenda "Should I drop the course?")" "ok: on Sunday's list (For Sunday)"
./life agenda --follow-up "Sister's exam results" >/dev/null
has "agenda lands in For Sunday" "$(awk '/^## For Sunday/,0' week.md)" "- Should I drop the course? ($TODAY)"
has "follow-up lands in Follow up" "$(awk '/^## Follow up/,/^## For Sunday/' week.md)" "- Sister's exam results ($TODAY)"
has "status counts the Sunday list" "$(./life status)" "for_sunday: 1 item(s)"
has "week prints the lists" "$(./life week)" "for_sunday:
  Should I drop the course? ($TODAY)"
has "review packet has last week" "$(./life review)" "last_week: agreed $TODAY"
has "review packet has the Sunday list" "$(./life review)" "Should I drop the course?"
./life week set --outcome "Next week" --follow "Sister's exam results" >/dev/null
has "last week is archived" "$(cat archive/weeks-"${TODAY%%-*}".md)" "- Ship the deck"
lacks "the Sunday list starts empty" "$(awk '/^## For Sunday/,0' week.md)" "drop the course"
has "follow-ups re-passed stay" "$(awk '/^## Follow up/,/^## For Sunday/' week.md)" "Sister's exam results"
lacks "follow-ups not re-passed go" "$(cat week.md)" "Amma's checkup"
./life agenda "Unsettled item" >/dev/null; ./life week set --outcome "Again" --agenda "Unsettled item (carried)" >/dev/null
has "an unsettled agenda item can be carried" "$(awk '/^## For Sunday/,0' week.md)" "- Unsettled item (carried)"
./life ritual review >/dev/null
printf '{"last_assistant_message": "Reply yes, then list anything else."}' | ./life gate >/dev/null 2>&1 && ok || bad "the meeting is never blocked between replies"
has "status still shows the meeting is owed" "$(./life status)" "pending: reviewed"
./life pending clear reviewed >/dev/null
printf 'Agreed: %s at the Sunday meeting.\n' "$(days_ago 9)" > a.tmp
awk -v l="$(cat a.tmp)" '/^Agreed:/{print l; next} {print}' week.md > w.tmp && mv w.tmp week.md
has "an old week stays in force" "$(./life status)" "(9 days ago), still in force"
awk -v l="Agreed: $(days_ago 20) at the Sunday meeting." '/^Agreed:/{print l; next} {print}' week.md > w.tmp && mv w.tmp week.md
out="$(LIFE_DOW=1 ./life status)"
has "a week this old doesn't steer today" "$out" "too old to steer today"
lacks "and its day line isn't served as today" "$out" "today: Mon"
echo $(( $(date +%s) - 2 * 86400 )) > .life/last-weekly-review
has "a Sunday two days after setup says the meeting is today" "$(LIFE_DOW=7 ./life status)" "review: Sunday, so the weekly meeting is today"
lacks "a weekday two days after setup does not" "$(LIFE_DOW=5 ./life status)" "weekly meeting is today"
echo $(( $(date +%s) - 6 * 86400 )) > .life/last-weekly-review
has "Sunday picks the meeting" "$(LIFE_DOW=7 ./life ritual)" "ritual: review (Sunday: the weekly meeting)"
./life reviewed >/dev/null
lacks "after the meeting, Sunday is a normal day" "$(LIFE_DOW=7 ./life ritual)" "ritual: review"
lacks "after the meeting, status stops calling it" "$(LIFE_DOW=7 ./life status)" "weekly meeting is today"

# --- back after a gap: the start says so, once
fresh setup
days_ago 9 > .life/last-start
has "status welcomes them back" "$(./life status)" "back: first session in 9 days"
./life start >/dev/null
lacks "only on the first session back" "$(./life status)" "back: first session"

# --- resume: back after a gap
fresh setup
sed -i.bak "s/^## 2026-09-24/## $(days_ago 40)/" current.md  # past the meeting's four-week archive window: the last stopped-at stays anyway
./life week set --outcome "Ship the deck" --day "Mon: cafe, deck first" >/dev/null
out="$(LIFE_DOW=1 ./life resume)"
has "resume shows today" "$out" "today: Mon: cafe, deck first"
has "resume shows Now" "$out" "n1 Retry tests from case 3"
has "after the meeting, resume still shows where they stopped" "$out" "test case 3 of 5"
has "resume says no replanning" "$out" "no replanning"
fresh
out="$(./life resume 2>&1)"; rc=$?; [ $rc = 2 ] && ok || bad "resume before setup" "$out"

# --- preferences by evidence
fresh setup
has "pref said" "$(./life pref said "I work better in cafes")" "ok: Said: I work better in cafes"
./life pref guess "Mornings after a late call go badly" >/dev/null
has "pref lands in Said" "$(awk '/^## Said/,/^## Seen/' preferences.md)" "- I work better in cafes ($TODAY)"
has "pref lands in Guessing" "$(awk '/^## Guessing/,/^## Trying/' preferences.md)" "- Mornings after a late call go badly"
out="$(./life pref try "Body double for admin" 2>&1)"; has "try needs a measure" "$out" "usage: ./life pref try"
out="$(./life pref try "Body double for admin" --check soon --measure "admin gets started" 2>&1)"; has "try needs a date" "$out" "--check needs a date"
./life pref try "Body double for admin" --check "$(days_ago 1)" --measure "admin gets started" >/dev/null
./life pref try "Phone in another room" --check 2099-01-01 --measure "fewer YouTube detours" >/dev/null
out="$(./life pref try "Third" --check 2099-01-01 --measure x 2>&1)"; has "at most 2 experiments" "$out" "2 experiments are running"
has "a due experiment shows" "$(./life status)" "experiment due (verdict at the Sunday meeting): Body double for admin"
lacks "a future experiment doesn't" "$(./life status)" "due (verdict at the Sunday meeting): Phone in another room"
has "review packet has it" "$(./life review)" "experiment due: Body double"
has "start shows what shapes plans" "$(./life start)" "said: I work better in cafes"
lacks "start leaves out guesses" "$(./life start)" "late call go badly"
out="$(./life pref move "a" retired 2>&1)"; has "move needs a unique line" "$out" "more than one line"
has "pref move" "$(./life pref move "body double" seen --why "admin got done 3 times")" "ok: moved to Seen"
has "moved line keeps its history" "$(awk '/^## Seen/,/^## Guessing/' preferences.md)" "[to Seen $TODAY: admin got done 3 times]"
lacks "moved line left Trying" "$(awk '/^## Trying/,/^## Retired/' preferences.md)" "Body double"
has "pref lists" "$(./life pref)" "trying:
  Phone in another room"
fresh; LIFE_DOW=5 ./life setup --name K --thing x --adhd trial >/dev/null
has "adhd trial is an experiment" "$(awk '/^## Trying/,/^## Retired/' preferences.md)" "ADHD-shaped replies"
has "the trial is judged on a Sunday a week or more away" "$(cat preferences.md)" "check $(date -d '+9 days' +%Y-%m-%d 2>/dev/null || date -v+9d +%Y-%m-%d)"
has "about the person points to it" "$(cat AGENTS.md)" "as an experiment in preferences.md"

# --- the page (needs python3 and curl; LIFE_PAGE_NO_BROWSER keeps the browser shut)
if command -v python3 >/dev/null && command -v curl >/dev/null; then
  fresh setup
  out="$(python3 -I .claude/page.py html)"
  has "page shows Now" "$out" "Retry tests from case 3"
  has "page greets by name" "$out" '<span class="who">Kavya'
  has "page shows where they stopped" "$out" "test case 3 of 5"
  has "page counts waiting days neutrally" "$out" "waiting "
  ./life add 'a <b>tag</b>' --now >/dev/null
  has "page escapes" "$(python3 -I .claude/page.py html)" "a &lt;b&gt;tag&lt;/b&gt;"
  export LIFE_PAGE_NO_BROWSER=1 LIFE_PAGE_PORT=$((20000 + $$ % 20000))
  U="http://127.0.0.1:$LIFE_PAGE_PORT"
  post() { curl -s -X POST -H 'Content-Type: application/json' -H "Origin: ${2:-$U}" -d "$1" "$U/act"; }
  has "page on" "$(./life page on)" "ok: the page opens at every session start"
  [ -f .life/page-on ] && ok || bad "page on leaves the flag"
  has "page add goes through life" "$(post '{"op":"add","text":"call the tailor"}')" "In the Inbox"
  has "page add lands in Inbox" "$(./life queue inbox)" "call the tailor ($TODAY)"
  has "page done" "$(post '{"op":"done","text":"Book the Passport Seva appointment (2 min: open the site, pick a slot)"}')" "Done."
  has "page done moved it" "$(./life queue done)" "Book the Passport Seva"
  has "page done is logged as a win" "$(sed -n '1,12p' current.md)" "- Book the Passport Seva"
  has "page still shows the last stopped-at" "$(python3 -I .claude/page.py html)" "test case 3 of 5"
  has "page done needs the exact item" "$(post '{"op":"done","text":"Book the"}')" "moved since"
  has "page refuses other origins" "$(post '{"op":"add","text":"x"}' http://evil.example)" "forbidden"
  ./life page off >/dev/null
  if curl -s "$U/whoami" >/dev/null; then bad "page off stops the server"; else ok; fi
  [ -f .life/page-on ] && bad "page off clears the flag" || ok
  ./life start >/dev/null
  if curl -s "$U/whoami" >/dev/null; then bad "start starts no page unless it is on"; else ok; fi
  touch .life/page-on; ./life start >/dev/null
  has "start opens the page when on" "$(curl -s "$U/whoami")" "\"root\""
  python3 -I .claude/page.py stop
  unset LIFE_PAGE_NO_BROWSER LIFE_PAGE_PORT
  fresh setup
  L="## $TODAY — Sunday meeting" awk '!d && /^## 20/ { print ENVIRON["L"]; print ""; print "Stopped at: next week'"'"'s focus: Ship the deck"; print ""; d = 1 } { print }' \
    current.md > c.tmp && mv c.tmp current.md
  out="$(python3 -I .claude/page.py html)"
  lacks "page skips an old copy's focus line" "$out" "focus: Ship the deck"
  has "and shows the stopped-at before it" "$out" "test case 3 of 5"
  d="$(python3 -c 'import datetime; print(("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")[datetime.date.today().weekday()])')"
  ./life week set --outcome "Two gym sessions" --day "$d: cafe, deck first" >/dev/null
  has "page shows today's agreed line" "$(python3 -I .claude/page.py html)" "cafe, deck first"
  awk -v l="Agreed: $(days_ago 20) at the Sunday meeting." '/^Agreed:/{print l; next} {print}' week.md > w.tmp && mv w.tmp week.md
  out="$(python3 -I .claude/page.py html)"
  lacks "page doesn't serve a week this old as today" "$out" "cafe, deck first"
  lacks "nor its outcomes" "$out" "Two gym sessions"
  has "page says the week is over" "$out" "The last agreed week is over"
  fresh setup
  lacks "page has no first step without ADHD mode" "$(python3 -I .claude/page.py html)" "first step"
  touch .claude/.adhd-always
  has "ADHD mode: the page ends on n1 as the first step" "$(python3 -I .claude/page.py html)" '<p class="lab">first step</p><p class="next"><b>Retry tests from case 3'
  ./life log --stopped "open the fixtures file" >/dev/null
  has "today's stopped-at point is the first step" "$(python3 -I .claude/page.py html)" '<p class="lab">first step</p><p class="next"><b>open the fixtures file'
  fresh setup
  out="$(python3 -I .claude/page.py html)"
  has "page shows Waiting" "$out" "<summary>waiting on (2)</summary>"
  has "and Done this week" "$out" "<summary>done this week (2)</summary>"
  touch .claude/.now-only
  out="$(python3 -I .claude/page.py html)"
  lacks "only Now: the page hides Waiting" "$out" "Tailor: blouse fitting"
  lacks "and Done this week" "$out" "Badminton Saturday"
  has "and still shows Now with its done buttons" "$out" '<span class="txt">Retry tests from case 3'
  has "each one" "$out" 'class="done" data-t="Book the Passport Seva'
fi

# --- help is agent-first
has "help lists ids" "$(./life help)" "Ids: n1 = first Now item"
out="$(./life frob 2>&1)"; rc=$?
[ $rc = 2 ] && ok || bad "unknown command exits 2"

# --- Claude Code hook runs the same command
fresh
hook="$(awk -F'"command": "' 'NF > 1 {sub(/",$/, "", $2); print $2}' .claude/settings.json | sed 's/\\"/"/g')"
out="$(CLAUDE_PROJECT_DIR="$T" sh -c "$hook")"
has "hook runs life start" "$out" "Not set up yet"

echo "life tests: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
