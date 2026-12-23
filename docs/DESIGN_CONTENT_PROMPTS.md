# Forma / فورمة — five design and content prompts

Written 23 December 2026 from an audit of the text, screens and code on `main`. They follow
`UI_UX_ENHANCEMENT_PROMPT.md`, which covered layout order; these cover wording, clarity and grouping.
Each block can be pasted into a coding session on its own. `AGENTS.md` overrides all of them.

**Shared rules.** Keep every testTag that still has a control, and every record type, calculation, stored
preference and backup format. Strings change in English and Arabic together, with matching placeholders.
No intake, training or health advice, no guilt, no new permission or network use. Check 48 dp targets,
light and dark, right to left, and 200% text. Finish with the `AGENTS.md` build and checks, then say
plainly what was and was not verified.

## 1. Plain words, one voice

**Found:** notes read like technical documentation ("immutable 1-serving recipe copy", "data coverage check");
the restore screen names an unrelated product; Arabic switches between Egyptian dialect and formal Arabic.

```markdown
Rewrite Forma's in-app text so someone tired, at the gym, understands each line on the first read.
- Say what happens to the person's data or what to do next. Drop how the code works.
- One idea per sentence, ideally under 15 words. No "immutable", "snapshot", "archive", "coverage",
  "provenance" or "window".
- Never name another product, a file format or a schema unless the person needs it to act.
- Errors say what went wrong, that saved data is safe when that is true, and the next step.
- Arabic is simple Modern Standard Arabic throughout, never dialect. Write it as Arabic, not word for word.
- Keep every honest limit (unlogged is unknown, AI-made demos, not medical advice), but say it once, briefly.
```

## 2. Personalize the exercise list

**Found:** "Discomfort & focus" stacked four full-width cards and five blocks of small print, hid its button
below the fold and never showed the effect of a choice.

```markdown
Redesign the discomfort and focus sheet as "Personalize".
- Two plain questions: "Go easy on" (areas) and "Train more" (muscles), each with one line of help.
- Areas are two-column tiles with a tick, not colour alone; one column at large text sizes.
- Clear stays at the top; the main button stays at the bottom and shows how many exercises will be listed.
- One short note on limits. Never call an exercise safe, unsafe or helpful, and never link an area to muscles.
- On a card, the note is one quiet line of text, not a warning box.
```

## 3. Coach: answer first

**Found:** the tab opened on an AI panel about "AICore" and a question box, with the week's numbers further
down. The same weekly review was also repeated on the Stats page.

```markdown
Reorder the Coach page so it answers "how was my week?" before asking for anything.
- Order: topic chips, weekly review, the records behind it, pending plan change, weekly check-in, past
  check-ins, then optional AI. An "Ask" chip opens the question box directly above the answer.
- The weekly review lives here only; Stats keeps its short seven-day highlights.
- Long record lists show five rows, then "Show more".
- The AI card explains itself in two sentences and shows one action at a time.
```

## 4. Stats: three clear groups

**Found:** eleven cards in no evident order: records, weight, training, food, muscles, calendar, BMI, sleep, measurements.

```markdown
Group the Stats page so a person can find a number by thinking "training, body or food?".
- After the seven-day highlights: Training (records, weekly trend, muscles, calendar), Body (weight, BMI,
  measurements, sleep), Food (nutrition trend), then export.
- Each group has one heading, marked as a heading for screen readers.
- Empty sections say what to log, in one line.
```

## 5. First run and exercise guide

**Found:** a new person met thirteen inputs before starting; the guide ended in a stack of loose text links.

```markdown
Make the first minute shorter and the exercise guide easier to act on.
- First run asks for name, goal, unit and weekly sessions. Height and daily targets sit behind one
  optional button and stay open when editing an existing profile. Skipping them saves nothing.
- In the guide, favourite and notes are real buttons side by side with icons; similar exercises open as
  chips; the person's own note is shown in its own block.
- Rest of the guide keeps its order: demo, muscles, steps, tools.
```

## Status

All five were carried out on Android on 23 December 2026. On iPhone, prompts 1 and 2 were; 3 to 5 were not.
See `CHANGELOG.md` for what shipped and `VALIDATION.md` for what was checked.
