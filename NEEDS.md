# Sanad: what we need, checked with the karpathy-guidelines

> Written 2026-12-17, after M0, M1, M3, M2 and Gemini were done (last commit `e7a51d5`).
> Sources: the track brief and your answers from 16 Dec, PLAN.md, and the app as it is today.
> The guidelines' four rules are used as the four tests below: think before coding, keep it simple, change only what you must, and define "done" as a check.

---

## 1. What the hackathon asks (facts we have)

- **Event:** Conf Muslim Hack 2026, run by an Arabic club.
- **Track:** Community-Led Crisis Response: "Build tools that help communities coordinate relief and support each other in an emergency."
- **The organisers' three example ideas:**
  1. Volunteers and people in need find each other in the first hours of a flood.
  2. Donations and supplies are tracked, so nothing is duplicated or lost between relief groups.
  3. Verified updates are shared where the signal is weak or down.
- **Sponsors:**
  - Kiro: 1,000 credits per participant, a spec-driven agentic IDE, and the team leads the 9:45 technical briefing.
  - Mobbin: a 3-month plan.
  - Nebius: credits not confirmed.
- **Deadline:** within one week of 16 Dec.
- **Your priority:** the app first, then the demo video; the deck and market research come later.

**Not known:** the judging criteria and their weights, the exact deadline, and what must be submitted.

---

## 2. Think before coding: what we assume

Each line is a guess. If one is wrong, the plan changes.

| # | Assumption | If wrong |
|---|---|---|
| A1 | The deadline is about 23 Dec 2026, so about 6 days are left. TODO verify the date, time and time zone. | Cut more from section 5. |
| A2 | Judges weigh five things equally: technical work, fit to the problem, impact, new ideas, presentation. | Shift effort toward the criterion with the most weight. |
| A3 | Judges see the app on your emulator screen. The APK on a GitHub release, the README, the video and the deck are our own plan, not the organisers' list. | Build what they ask for first. |
| A4 | There is no extra theme rule beyond the track. Mosques as relief centres, the name Sanad and Arabic support fit the event anyway. | Add what the rule needs. |
| A5 | AI isn't required. Gemini isn't a sponsor; it's an extra. | Make the AI part of the demo. |
| A6 | Arabic on screen will matter to an Arabic club's judges, but only if a native speaker has checked it. | Drop Arabic to the roadmap. |
| A7 | You build alone, so every item must fit one person's time. | (none) |

---

## 3. Questions, answered 2026-12-17

| Question | Your answer | What it changes |
|---|---|---|
| How will judges see the demo? | "I'll show my emulator screen." | No real phones are needed. The QR hand-off is shown between two emulators side by side (see D1). |
| Keep phone-to-phone mesh sync (M4)? | Cut it. | Roadmap slide only. |
| How far should Malay and Arabic go? | The demo path only. | Malay and Arabic for the demo screens; Arabic right to left. |
| Should the demo's posts follow the language? | No (2026-12-18). | The demo's crisis name, needs, bulletins and centres stay in English; only the app's own text is translated. |
| Does using Kiro count? | "Proceed with Claude Code." | No Kiro work. |

**Still not known:** the judging criteria, the exact deadline, and the organisers' submission list (A1–A3).

---

## 4. Where the app stands against the brief

| Track idea | Module | Built | Demo step |
|---|---|---|---|
| 1. Find each other | Help Board (M1) | Yes, plus "Say it in words" (phone rules, Gemini optional) | 2, 3 |
| 2. Nothing duplicated or lost | Supply Ledger (M2) | Yes | 6 |
| 3. Verified updates, weak signal | Verified Bulletins + QR (M3) | Yes | 4, 5 |

**The demo script (PLAN.md section 8), step by step:**

| Step | Today |
|---|---|
| 1. The story | Fine |
| 2. A family posts a need, and it shows red at the top | Built. "Say it in words" can read Malay with no signal. |
| 3. A boat volunteer taps "I'll go" | Built. TODO check that it reads well on one phone. |
| 4. A signed bulletin goes to a 2nd phone by QR, in airplane mode | Built. On screen: a 2nd emulator receives it (see D1). |
| 5. A fake bulletin shows "Unverified" | Built (in the demo data) |
| 6. Supply transfer, then the receipt QR | Built. Typing the code works on one emulator. |
| 7. I'm Safe: one tap | Built 2026-12-17 (green button on Me) |
| 8. The Limits page, then the roadmap | Limits built 2026-12-17 (Me → Limits); roadmap slide not made |

**Gaps outside the script:**
- **Map offline:** fixed 2026-12-17. The old server, `tile.openstreetmap.org`, did not answer from this PC's network, so the map was blank even online. The map now uses the Humanitarian (HOT) style hosted by OpenStreetMap France, and keeps tiles it has shown for 7 days. Checked on the emulator: in airplane mode, after closing and reopening the app, the Help map still shows streets. Areas never opened online stay blank.
- **Me tab:** language switch, low-power switch and Limits added 2026-12-17.
- **Malay and Arabic:** done 2026-12-18 for every screen, not only the demo path; Arabic runs right to left. Checked on the emulator: all four tabs in both languages, plus a need card and the trust sheet in Arabic. The demo's own posts (crisis name, need notes, bulletins, centre names) stay in English by choice. In Arabic, a Latin name ending in a full stop and shown on its own ("Hafiz Z.") shows the stop on the wrong side. Not checked by a native speaker (TODO verify).
- **Launcher icon:** done 2026-12-18. The home screen, recent apps and the splash screen show the app's heart-hand mark on green.
- **Needs and offers stay on one phone:** QR codes carry crises, updates, keys, centres and pledges, but not needs or helper offers. The README says so under Honest limits.
- **README and release APK:** done 2026-12-18. The README is at the repo root. The release APK (71 MB, Android 7.0+, debug-signed, no key inside) installs on a cleared app and runs the demo on the emulator.
- **Repo:** has no GitHub remote yet, so there's nowhere to put an APK release.
- **SOS:** "SMS 999" opens the SMS app with no recipient. Whether 999 accepts SMS in Malaysia is unverified (TODO verify).

---

## 5. Keep it simple: build, cut

**Build (smallest set that finishes the demo), with the method for each.**
Each method was found with the ponytail skill's ladder (DietrichGebert/ponytail), taking the first rung that fully works: skip it, reuse code we have, use the platform, use an installed package, write one line, and only then write new code.

| # | Item | Rung | Method | Skipped (named, not built) |
|---|---|---|---|---|
| 1 | I'm Safe, one tap (step 7) | Reuse | SOS already finds the place and opens the SMS app with a filled message. Share that one helper; I'm Safe calls it with "I am safe." | Saved family contacts (the SMS app picks who), sending by itself, mesh broadcast, a "last check-in" time (we only know the SMS app opened, not that it sent) |
| 2 | Limits (step 8) | Reuse | `showInfoSheet` in kit.dart, one tap from Me. The text comes from PLAN.md section 7, cut to what is built (no mesh). | A separate page |
| 3 | Me settings | Reuse | `LanguageButton` from the welcome page, and `setLowPower` / `lowPower` already in the store and kit. Two rows on Me. | Turning low power on by itself at 20% battery |
| 4 | Offline map | Installed package, one setting | flutter_map 8.4 caches every tile it shows. HOT tiles count as fresh for only about 14 hours, and a stale tile is dropped when offline, so the cache keeps tiles fresh for 7 days (`overrideFreshAge`). Open the demo area online before recording, then switch to airplane mode. | Downloading tiles ahead (no bulk downloads; ship a tile package if ever needed) |
| 5 | Malay and Arabic, demo path | Reuse | One table, `l10n/words.dart`, holds each string in English, Malay and Arabic side by side for `t()`; `Lang.rtl` already existed. A test fails if any `t()` string or option label has no row. A native speaker checks them (TODO verify). | Demo posts in other languages |
| 6 | Launcher icon | Platform | An Android adaptive icon in XML: the app's own heart-hand mark as a vector, on the accent green. The shape is taken from the Material Icons font in the Flutter SDK (CC BY 4.0, credited in the README), plus round PNGs for Android 7 and older. | `flutter_launcher_icons` (a new package for a few files); a themed (monochrome) icon for Android 13 and later |
| 7 | README, release APK | Platform | `flutter build apk --release`. The Flutter template signs it with the debug key. Shortcut: fine for a hackathon download; a real keystore is needed before the Play Store. | A GitHub release until the repo has a remote (your call) |
| 8 | QR hand-off on screen | Reuse | The scan page can already read a QR from a photo. On one emulator: save the QR, tap "Remove demo" so it acts like a new phone, then scan the photo; it should show Verified (TODO check). A 2nd emulator is the other way, if this PC runs two smoothly. | A camera trick |

**Cut to the roadmap slide** (recommended; nothing is deleted from the code):
- Nearby mesh sync (M4): you chose to cut it.
- Firestore cloud sync (already decided: none).
- SMS gateway, coordinator web dashboard, voice input.
- "Check on neighbour" registry, trust levels beyond the coordinator badge, scam-safe donation checks.
- Turning low-power on by itself at 20% battery (a switch is enough).
- The 100-need simulation, unless time is left. If it runs, its numbers are labelled "simulated", with the test conditions.

**Already built but not in the demo:** 12 crisis types, the Gemini summary card. Keep them, but don't spend more time on them.

---

## 6. Done means (each one is a check)

| # | Done when | How we check |
|---|---|---|
| D1 | Steps 1–8 run in airplane mode, in under 3 minutes, with no crash | A timed dry run on two emulators side by side. Emulator B receives A's QR with "scan from photo" or with its camera set to the webcam (TODO check which works, and that this PC runs two emulators smoothly). |
| D2 | The Help map reads well offline | Airplane-mode screenshot of the Help tab |
| D3 | I'm Safe opens SMS with the status and location in one tap | Emulator shows the SMS app with the text filled in |
| D4 | The Limits page lists the limits in PLAN.md section 7 | Screenshot, one tap from Me |
| D5 | Malay and Arabic cover the demo path, Arabic right to left, no English left over | A screenshot of each demo screen per language; a native speaker check (TODO verify) |
| D6 | Code is healthy | `flutter analyze` clean, all tests pass, screenshots after each piece |
| D7 | It ships | The release APK installs on a clean emulator; README has Honest limits; no key in git |
| D8 | Numbers are honest | Every number in the video or deck has a source or a "simulated" label; none made up |

---

## 7. Change only what you must (from here on)

- No more restyles unless you ask for one.
- Each piece in section 5 touches only its own files; working M1–M3 code isn't refactored.
- Dead code that was already there gets mentioned, not deleted.
- Every changed line traces back to an item in section 5.
