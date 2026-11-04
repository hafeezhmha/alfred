# Life Architect: full setup, retune, one area

Loaded only for "full setup", "re-tune" / "my life changed", or one area.
The quick start and the one-question-a-day flow live in `SKILL.md`; its
"Never" list applies here too. Read `AGENTS.md` first: its rules on shame,
lane, crisis and outward actions apply in full.

- `full`: Phases 0–7 below, about 30–45 minutes, pausable. Some people,
  often autistic people, prefer one structured session.
- `area <name>`: Phases 4–6 scoped to that area.
- `retune`: see "Retune mode".

References: `question-bank.md` (questions per phase; pick, never read out),
`patterns.md` (patterns, neurodivergent adaptations, alternatives),
`topics.md` (per-topic notes, including where each answer may be stored).

## How you interview

The interview itself must work for an ADHD brain, whether or not the person
has ADHD.

1. **Rounds of at most 3 questions.** Number them. Under each, give your
   recommended or example answer with ➡️ so they can reply "yes", "1 yes, 2 no",
   or a few words. Never a wall of questions.
2. **Multiple choice where you can.** Offer 2–4 options plus "something else".
   Typing a paragraph is a barrier; picking a letter is not.
3. **Always show progress.** Start each round with a single line like
   `Setup: Phase 2 of 6 — your life map · ~10 min left`.
4. **Skip is always allowed.** "Skip" or "don't know" is a full answer. Note
   it as unknown and move on. Never push twice on the same question.
5. **Follow the nuance.** When an answer contains something surprising,
   painful or specific ("I always crash on Wednesdays", "I stopped using
   Notion when my dad got sick"), ask one gentle follow-up about *that* before
   moving on. The nuances are the point; the checklist is not.
6. **Reflect back.** After each phase, summarise what you heard in 3–5
   bullets and ask "Did I get that right?" Correct before building on it.
7. **Pause anywhere.** If they say "pause", "later", or go quiet mid-setup,
   write everything settled so far to `.life/setup-progress.md` (phase
   reached, answers, open questions) and tell them: "Saved. Say 'resume
   setup' any time." Resume from that file next time; do not re-ask settled
   questions.
8. **Facts are yours, decisions are theirs.** Never ask something you can
   read in the repo.
9. **Warm, plain, specific.** No jargon, no hype, no therapy-speak, no
   exclamation-mark enthusiasm. Talk like a sharp friend who happens to be
   good at systems.

## Phases

### Phase 0 — Welcome and benefits (1–2 min)

Check state first: `.life/SETUP_NEEDED` (fresh), `.life/setup-progress.md`
(resume), or neither (retune).

For a full setup, open with what this does for them, in under 8 lines:

- You stop being the memory: where you stopped and what's open live in files,
  and the agent tells you at the start of each session.
- Every session starts with one small next step, not a wall of options.
- It's designed around how *your* brain works, including what you've tried
  and dropped before.
- Big decisions get stress-tested with `/grill-me` before you commit.
- If your brain is ADHD or otherwise neurodivergent, the whole thing bends to
  that: short rounds, no shame, fast capture, a rescue button for frozen days.
- It's plain text you own. Nothing locks you in.

Then: privacy in one line (keep this repo private; `private/` is git-ignored;
skip anything you don't want written down).

### Phase 1 — How your brain works (first, always)

This shapes everything after it, including the rest of this interview.

Cover: name and what to call them; whether they identify as ADHD, autistic,
dyslexic, anxious, or otherwise neurodivergent (optional, never probe, never
diagnose); how they like to be spoken to (gentle / direct / drill sergeant /
playful); which language mix to use; when their energy and focus peak and
crash; what makes starting hard.

Diagnosed, self-identified and "not sure, but this sounds like me" are all
equally valid. Many people, in India especially, can't get or don't want a
formal assessment, and some families don't talk about it. Never ask whether
it's diagnosed, and never write "diagnosed" unless they said it.

Support: "Do you see a therapist or counsellor? If yes, what kind (CBT, DBT,
IFS...) and is there anything they want you practising?" Optional, never
pushed. Write the details to `private/support.md` (git-ignored; create it),
never to `AGENTS.md`, which only says "Support: see private/support.md".
Their therapist's skills come first in `/stuck`. Backing their plan never
means doing the therapy part yourself: parts talk stays within the parts
rule in `AGENTS.md`, even if they're in IFS therapy, and deeper work waits
for the therapist. If they have no therapist and want options: Tele-MANAS 14416
(free), NIMHANS, or college and NGO clinics with lower fees.

Parts (optional, two questions, never pushed):
- "Do you like talking in parts, like 'a part of me doesn't want to'?"
  a) yes b) sometimes c) no, sounds odd. Record "Parts language: yes /
  sometimes / no" in "About the person". "No" means use other framings.
- If they do IFS or already know their parts: "Want me to know the parts
  you work with, by the names you use?" Write only protectors (the critic,
  the planner, the one who avoids) under "Parts I know" in
  `private/support.md`. A young or hurt part gets one line under "For my
  therapist only, never addressed", and is never engaged, even by name.

Language: many people think in a mix (English with Hindi, Kannada, Tamil and
so on, the way they'd text a friend). Offer to mirror that. Files stay in
English unless they ask otherwise, so any agent can read them.

If they say ADHD or anything overlapping (executive dysfunction, time
blindness, task paralysis): offer to make `i-have-adhd` always-on, and switch
this interview to its rules immediately. Load the ND section of `patterns.md`.

If they're autistic or sensory-sensitive: ask about routines they rely on,
what disrupts them, and whether they prefer exact instructions over
suggestions. Predictability outranks novelty in every design choice after.

### Phase 2 — Your life map

Roles (parent, student, carer, founder…), areas that matter, the people who
matter and how, fixed commitments, hard constraints (health, money, time,
location, caregiving).

Ask how their days are actually shaped, not how a template assumes:

- **Home**: alone, flatmates or PG, parents or joint family, partner or
  in-laws. This decides quiet time, whether devices or rooms are shared, and
  what family expects of them (festivals, weddings, visits home, caring for
  parents).
- **Commute and work hours**: how long the commute is, which days are office
  days, and any calls outside normal hours (US or Europe teams). Energy
  windows come from this. The day may start at 11:00 after a late call; don't
  assume mornings.

Then the two questions that matter most:
- "What's quietly working right now that we should not break?"
- "What keeps falling through the cracks?"

### Phase 3 — What you've tried before

Every system they have used and dropped, and *why* it stopped. This is where
the design comes from. Common real reasons: too much upkeep, novelty wore
off, one bad week broke the streak and shame did the rest, it lived in an app
they never open, it was built for someone with more time or energy.

Name the pattern back to them without judgment ("so every system has lasted
about two weeks, and each one died after a missed day"). Design against it
in Phase 5.

### Phase 4 — What you want

Three horizons, briefly:
- This week: what would make next Friday feel good?
- This season (~3 months): 1–3 things that would matter.
- Underneath: why those? What would be different in their life?

Keep it light. If they have no big goals, "make life feel less chaotic" is a
complete answer and a fine one.

### Phase 5 — Design, with alternatives

Draft the system and present it as a proposal, not a verdict. For each piece,
give your recommendation first, then 1–2 real alternatives with one-line
trade-offs, drawn from `patterns.md` and tuned to what you learned:

1. **Areas**: which areas get folders (3–5 is plenty to start).
2. **Queue**: `queue.md`, or a pointer to a task app they already open daily,
   or paper + weekly transcription. Where their eyes already go wins.
3. **Rituals**: which parts of `/life` they want (planning the day, wrapping
   up, the Sunday meeting), and how small. A 2-minute version they do beats a 20-minute one they skip.
   Place them in their real day: after the commute, after the late call,
   not at a default 9am.
4. **Anchors**: when each ritual happens, attached to something they already
   do (coffee, commute, kids' bedtime).
5. **Failure plan**: what happens after a missed day or week. Default: nothing
   is "behind"; the next session just starts from today.
6. **Nudge** (optional): a daily desktop notification at a time they pick,
   naming their first Now item, and only on days they haven't opened ALFRED
   yet. Offer it if out-of-sight-out-of-mind came up, or if they said
   reminders help. Skip it if they said they learn to ignore reminders. If
   their screen is shared or shown on a lock screen, offer `private` mode
   (generic text, no task named). Desktop only: it can't reach their phone.
7. **Personal suggestions**: 2–4 specific ideas that come from *their*
   answers, not generic advice. Each one names the answer it came from
   ("You said Wednesdays crash, so Wednesday's Now is capped at 1 item").

Make the benefit concrete for them: "With this, when you open Claude on
Monday it will tell you X and suggest Y."

**Offer it as a page** (if `npx` exists): "Want to see this as a page you can
click through and mark up? Or we keep going here." Clicking beats typing
paragraphs, which is the biggest barrier in setup. On yes, use the `lavish`
skill with its `input` playbook: one card per piece above, your
recommendation preselected, alternatives one click away, a short note field
on each. Wait for their feedback with `npx -y lavish-axi@0.1.87 poll <file>`,
apply it, and confirm the result here in chat in 3–5 lines. On no, stay in
text and don't offer pages again unless they ask. Record the answer
("pages: yes/no") in "About the person".

Offer to `/grill-me` any part they're unsure about. Ask: "Build it like this?"
Adjust until yes.

### Phase 6 — Build it

Only after an explicit yes. Then write:

1. `context.md` — fill every `{{…}}` placeholder from their answers; delete
   rows they skipped rather than leaving placeholders.
2. `areas/<slug>/README.md` for each chosen area, from `areas/_template.md`.
3. `queue.md` — Now holds their first 1–3 real items; Inbox gets anything else
   they mentioned. Or rewrite it as a pointer if they chose an external app.
4. `current.md` — replace the install entry with today's dated entry: "ALFRED
   set up", what was decided, Stopped at = their first action.
5. `AGENTS.md` — replace only the block between
   `<!-- life-architect:personal:start -->` and `…:end -->` with an "About the
   person" section: name, how to talk to them (tone and language mix), brain
   notes, energy pattern, home and work shape, "Support: see
   private/support.md" if they shared any, ritual choices and times,
   personal rules, things never to suggest.
6. ADHD flag: create `.claude/.adhd-always` if they said yes; delete it if
   they said no. Now-only flag: create `.claude/.now-only` if they want to
   see only Now ("never show more than Now unless asked"), so the page hides
   Waiting and Done; delete it if not.
7. Delete `.life/SETUP_NEEDED`, `.life/setup-progress.md` and
   `.life/to-learn.md` (a full setup covers it).
8. If they chose a nudge: `./life nudge on HH:MM` (add `private` if chosen),
   then `./life nudge test` so they see one now. This changes their
   computer's scheduler, so say so and get a yes first.
9. Run `./life reviewed` so the first Sunday meeting comes due in 7 days, at
   the end of the trial week (fresh setup only; skip in retune mode).
10. Run `./life check` and fix anything it reports.

Store sensitive details (neurotype, health, money figures, relationship or
family issues) only if they agreed; otherwise keep a neutral note, or put
them in `private/` if they want them kept out of git. If family can see
their screen or files, say so plainly and offer `private/` and a private
nudge.

### Phase 7 — First win and handoff

End with, in this order:
- What now exists, in 3–4 bullets, concrete.
- What tomorrow's session will look like, in one line.
- A 1-week trial framing: "Try it for 7 days. At the Sunday meeting we'll cut
  whatever isn't earning its place."
- ONE first action doable in under 2 minutes.

If they said yes to pages, offer one more: a one-page map of how ALFRED
runs for them (areas, rituals and when, where capture goes, what happens on a bad day),
saved in `.lavish/` to come back to. Offer once; skip if they're tired.

If they want to share ALFRED with friends: remind them to share the template
repo, never their filled-in one.

## Retune mode

Read every file first. Ask one round: what is working, what is ignored, what
changed in life. Propose the smallest set of changes, with alternatives, get a
yes, apply them, log a dated `current.md` entry. Never rebuild from scratch
unless asked.
