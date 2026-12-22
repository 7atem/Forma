# Forma / فورمة — Full iOS & Android Assessment Prompt (`0.7.0-alpha07`)

This document captures the current verified snapshot of **Forma / فورمة** across Android, iPhone, and Apple Watch, followed by a reusable **Full Assessment Prompt** you can run in any engineering, QA, or release-readiness audit.

---

## 1. Current Verified Snapshot (`0.7.0-alpha07`)

| Dimension | Android (`app/` + `core/*`) | Apple (`apple/` — iOS 17+ / watchOS 10+) |
| :--- | :--- | :--- |
| **App ID / Version** | `com.formacoach.app` · `0.7.0-alpha07` | `com.formacoach.apple` (+ `.watchkitapp`) · `0.7.0 (7)` |
| **Storage & Encryption** | Encrypted Room **v10** + SQLCipher (explicit `1→2→3→4→5→6→7→8→9→10` migrations, raw-key mode for new DBs, passphrase preserved for existing) | OS-protected `forma.json` (`LocalStore.swift`) |
| **Exercise Catalog** | **74** exercises · **14** muscle groups · **21** detailed regions (incl. `FOREARMS`) | Same canonical generated catalog (`FormaCore`) |
| **Exercise Media** | **74** `960×640` WebP stills · **37** MP4 videos (tap-to-pause, scrubber, `1×`/`0.5×`) · 12 procedural 3D clips hidden behind feature flag | Same 74 WebP stills + 37 MP4 videos (`AVPlayer` seek-to-zero loop, tap-to-pause, scrubber, `1×`/`0.5×`, Reduce Motion tap-to-start) · 3D hidden behind `ExerciseGuideFlags.enableProcedural3DMotion = false` |
| **Localization (EN / AR RTL)** | **1,300** synchronized EN/AR string keys | **471** synchronized EN/AR string keys |
| **Section Info Bubbles** | **37** Android sections (`catalog/section-info.json`) | **39** iPhone sections (`catalog/section-info.json`) |
| **Training & Cardio** | Programs, supersets/circuits, freestyle, custom exercises, cardio/timed activities, PRs/1RM, plate visualizer, recap share, 7-day heat map | Matching 4-tab iPhone app + Watch logger + v2 `.formaworkouts` bridge, cardio, custom exercises, freestyle, favorites, gym steppers, plate calculator & warm-up ramp, workout recap |
| **Nutrition & Body** | 42 starter foods, Open Food Facts lookup + barcode, immutable snapshots, meal combos, copy meal day, Food-Swap, hydration, supplements, BMI, tape measurements | Matching Eat tab (date switcher, grouped diary, edit meals, 42 starter foods, barcode scanner, Food-Swap, combos, copy meal day, hydration, supplements, BMI, tape) |
| **Health Integrations** | Read-only **Health Connect** (weight, exercise sessions, sleep) in separate encrypted tables | Read-only **Apple Health / HealthKit** (workouts, body mass, sleep), separate from Forma logs |
| **Reminders** | Opt-in local alarms (meals, water, workout, weekly), weekdays, skip-if-logged (incl. cardio), `+250 ml` action, 1 h snooze, one-time Today offer | Opt-in `UNUserNotificationCenter` reminders (same 4 kinds, weekday schedules, skip-if-logged, re-armed on foreground/log change, one-time Train offer) |
| **Exports & Backup** | `FORMABK1` authenticated encrypted backup + Training/Nutrition/Measurements CSV | `FORMAIB1` authenticated encrypted backup (PBKDF2 + AES-GCM, preview-then-confirm restore) + Training/Nutrition/Measurements CSV (`FormaCore`) + v2 `.formaworkouts` watch/file bridge |
| **Weekly Review & Theme** | Deterministic 7-day weekly review, check-in & confirm/cancel schedule proposal, System/Light/Dark | Deterministic 7-day weekly review, check-in & confirm/cancel schedule proposal (`WeeklyReviewEngine`), System/Light/Dark (`FormaThemeMode`) |
| **Known Platform Gaps** | — | Cross-platform encrypted archive conversion (`FORMABK1` ↔ `FORMAIB1` remain platform-specific schemas); optional on-device Gemini Nano fact highlighting is Android-only |
| **Verification Status** | Verified locally on Windows (8 Python static checks, JVM tests, debug/release builds, Android lint; emulator tests logged in `docs/VALIDATION.md`) | Static checks locally + **`macos-15` GitHub Actions CI** (`swift test`, XcodeGen, iOS/watchOS simulator builds, unsigned ARM64 IPA with embedded Watch app, HealthKit entitlements, and MP4 count check). **Not yet tested on physical iPhone or paired Apple Watch.** |

---

## 2. Reusable Full Assessment Prompt

Copy and paste the prompt below into an engineering or QA review session whenever you want a deep, evidence-backed audit of both Android and iOS/watchOS updates:

```markdown
You are conducting a full, evidence-based technical, UX, privacy, and release-readiness assessment of **Forma / فورمة** (Android Jetpack Compose + Room v10/SQLCipher, and native SwiftUI iOS 17+ / watchOS 10+ under `apple/`).

### Hard Rules & Honesty Standards
- Never claim Apple runtime, simulator, or physical-device validation on Windows. Distinguish strictly between: (a) local Windows static/Gradle checks, (b) `macos-15` GitHub Actions CI builds, and (c) physical device testing.
- Never touch or reference `D:\Vault Brain` (Nemory is a separate preserved product).
- Never hand-edit generated files (`ExerciseMuscles.Generated.*`, `ExerciseGuides.Generated.*`, `ExerciseMotion.Generated.*`, `SectionInfo.Generated.*`).
- Cite exact file paths, line numbers, test names, and command outputs for every finding.

### Assessment Scope (Audit All 7 Pillars)

1. **Automated & Build Health**
   - Run all 8 Python static validators:
     `check_localization.py`, `check_apple_sources.py`, `generate_exercise_catalog.py --check`, `generate_exercise_guides.py --check`, `generate_exercise_motion.py --check`, `generate_section_info.py --check`, `check_exercise_art.py`, `check_exercise_video.py`.
   - Run sequential Android verification (`--max-workers=1`):
     `:core:coach:test :core:wearables:test :core:backup:test :app:assembleDebug :app:lintDebug :app:assembleRelease`.
   - Audit `.github/workflows/android.yml` and `.github/workflows/apple.yml` for any missing CI assertions (IPA contents, Watch app embedding, HealthKit entitlements, MP4 bundling, Swift tests).

2. **Android vs. iOS/watchOS Feature Parity & UX Consistency**
   - Compare every core flow across both platforms: Onboarding/Profile, Today/Home, Train (Programs, Active Workout, Cardio, Custom Exercises, Discomfort & Focus), Eat (Diary, Date Switcher, Starter Foods, Barcode/OFF, Copy Meal Day, Hydration, Supplements), Progress (7-day Highlights, Trends, Heat Map, BMI, Tape, Sleep, Health Import), and Settings (Reminders, Exports, Backup, Language/Theme).
   - Flag behavioral divergences, missing error states, touch-target violations (<48 dp Android / <44 pt iOS), or redundant UI controls.

3. **Data Integrity, Encryption & Migrations**
   - Verify Room v10 migrations (`1→2→3→4→5→6→7→8→9→10`), SQLCipher raw-key vs. legacy passphrase handling (`forma_db_key_mode`), `FORMABK1` backup/restore transactionality, and immutable food/recipe/plan snapshots.
   - Verify iOS `LocalStore.swift` atomic persistence, v1/v2 `.formaworkouts` transfer compatibility, and watch outbox ACK durability.

4. **Exercise Catalog, Media & Safety Guardrails**
   - Verify all 74 WebP stills, 21 detailed muscle regions, 12 motion clips (and feature-flag state), and 37 MP4 videos (`check_exercise_video.py --release` gate status).
   - Inspect Android (`ExerciseVideo.kt`) and iOS (`ExerciseVideoView.swift`, `ExerciseDetail.swift`) video playback, Reduce Motion handling, tap-to-pause, slow-motion (`0.5×`), and muscle-highlight overlay placement.
   - Confirm zero health diagnoses, zero automatic calorie/load prescriptions, zero guessed cardio calories/HR, BMI shown as number only, and Discomfort & Focus never labels exercises safe/unsafe/therapeutic.

5. **Privacy, Offline-First & Constrained AI Boundaries**
   - Confirm zero accounts, zero analytics/telemetry, `INTERNET` scoped strictly to keyless Open Food Facts (ODbL), read-only Health Connect / Apple Health kept isolated from Forma logs and backups, and optional Gemini Nano bounded to known fact IDs (64 tokens / 15 s, foreground-only).
   - Verify opt-in reminders never include logged user data and non-exported Android receivers guard write actions (`+250 ml`).

6. **Bilingual English & Arabic (RTL) Quality**
   - Check EN/AR key parity, placeholder matching, numeric input normalization (Arabic-Indic digits), RTL mirroring rules (never mirror left/right exercise still phases or 3D mannequin), and large-text (200%) resilience.

7. **Release Gates & Prioritized Next Actions**
   - Cross-check `docs/RELEASE_CHECKLIST.md`, `docs/VALIDATION.md`, and `docs/ROADMAP.md` against actual code and CI state.

### Required Output Format
1. **Executive Verdict**: Go / No-Go status for Alpha QA vs. Public Release.
2. **Verification Matrix**: Exact commands run + pass/fail counts + what remains unverified on hardware.
3. **Platform Parity Table**: Android vs. iPhone vs. Apple Watch with exact gaps.
4. **Findings Ranked by Severity**:
   - **P0 (Release Blockers)**
   - **P1 (High-Impact Bugs / Parity Gaps)**
   - **P2 (UX / Polish / Tech Debt)**
   Each item must include: platform, file path(s), root cause, and concrete fix.
5. **Recommended Execution Plan**: Ordered next 3–5 concrete deliverables with verification criteria.
```
