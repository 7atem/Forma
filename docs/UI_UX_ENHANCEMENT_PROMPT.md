# Forma / فورمة — UI & UX enhancement prompt

Written 22 December 2026 from a walkthrough of `0.7.0-alpha07` on an API 37 phone emulator (1280×2856, English, light). It covers Android first; the iPhone section can only be verified on a Mac or in CI. Copy the block below into a coding session. Section 4 records what has been done.

## 1. Prompt

```markdown
You are the product designer and Compose engineer for Forma / فورمة. Raise the UI and UX as far as the
existing product allows, without adding features. Read AGENTS.md first; its rules override this prompt.

### Goal
Someone mid-workout, one-handed and tired, or logging a meal in ten seconds, finds the next action without
scrolling or reading. Every screen answers "what do I do now?" before "how am I doing?".

### Principles, in priority order
1. Task first. The screen's main action is visible without scrolling on a 6.3" phone at default text size.
2. Say it once. A number, title or control appears once per screen.
3. Feedback where the thumb is. The result of a tap appears next to it or in a fixed place, never above
   the scroll position.
4. Honest labels. A title describes exactly the data beneath it (one session is not "7 days"; a past date
   is not "today").
5. Nothing floats over content the user needs, and nothing is cut off in English or Arabic.
6. Calm. One solid primary button per view; everything else tonal, outlined or text.

### Work, by screen
Shell
- The top bar names the current tab. Remove slogan headings that repeat it.
- The quick-log button hides while scrolling down and returns on scroll up or at the end of the page.
- With the keyboard open, content must not reserve space for the hidden navigation bar.
- Tab changes fade briefly; no motion when the system has animations turned off.
Today
- Order: greeting with a one-line summary, weekly card with the main action, week strip, quick start,
  metrics, food, reminder offer, next step, milestones.
- During a workout the weekly card shows that workout; do not also show the live banner.
Train
- Rest timer lives in a fixed bar above the navigation: time, progress, −15, +15, stop. It says when rest
  is over. Remove the duplicate badge and in-page card.
- One way to do each thing: the steppers own ±1 step, so quick chips keep only rep presets and larger jumps,
  in a single scrolling row.
- The session summary's muscle map is titled for that session.
- In History, records come before export.
Eat
- Previous day / date / next day in one row; never allow a future day.
- Order: day summary, logged entries, add food (search, my foods, re-log, manual), water, supplements.
Progress
- Titles fit one line on a phone. Empty cards say what to log.
Settings
- Every choice shows its full label. No truncated chips.

### Constraints
- Keep every existing testTag, record type, calculation, database schema and backup format.
- All strings in values and values-ar with matching placeholders. Avoid count + noun phrases that break
  at 1 ("1 sets"); prefer "Sets: 1". Check RTL; never mirror exercise stills.
- Touch targets at least 48 dp. Text contrast at least 4.5:1 in light and dark. Works at 200% text.
- No streak pressure, no intake or training advice, no health claims, no new network or permission use.
- Section info text (catalog/section-info.json) must still match behaviour.

### Definition of done
- The AGENTS.md build, unit test, lint and static checks pass.
- `:app:connectedDebugAndroidTest` passes on a disposable emulator.
- Screenshots of every tab in English light, English dark, Arabic, and 200% text, inspected for clipping,
  overlap and order.
- CHANGELOG and VALIDATION state what ran and what did not. Never claim iPhone runtime results from Windows.
```

## 2. Findings behind it

| Screen | Seen in `0.7.0-alpha07` | Severity |
| :--- | :--- | :--- |
| Train | Saving a set starts the rest timer in a card at the top of the page, off screen from the Save button | High |
| Today | Main action below the fold, under three informational cards; active workout shown twice | High |
| Eat | "Add food" is below water and supplements; the toolbar wraps to two rows | High |
| All tabs | The quick-log button covers Manage, info and export controls | High |
| Settings | Appearance options read "Sys / Lig / Dar" | High |
| Train → History | One session's muscles are titled "7-day body heat map" | High (misleading) |
| Eat | A past date with no entries says "No meals logged today" | Medium (misleading) |
| Train | ±2.5 kg offered by both steppers and chips; rest time shown three times; "Lock-screen timer" broken over three lines | Medium |
| Shell | Brand bar plus slogan heading use about a fifth of the screen on every tab | Medium |
| Various | "1 sets"; badges invisible on cards of the same colour | Low |

## 3. iPhone follow-up

Apply the same principles to `apple/` in a separate change. Verify it with the macOS CI build and a physical iPhone; Windows checks are source checks only.

## 4. Status

See `CHANGELOG.md` for what shipped from this prompt and `VALIDATION.md` for what was run.
