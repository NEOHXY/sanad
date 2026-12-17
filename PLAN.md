# GOTONG — Full Build Plan

> Hand-off file for a new Claude Code session. Read this whole file before doing anything.
> Written 2026-12-16. The plan follows the playbook the team used to build AWASBOT.

---

## Decisions (2026-12-16, from the user) — these override the rest of this file

- **Hackathon:** Conf Muslim Hack 2026, run by an Arabic club. Judging criteria and weights: not known yet (treat the five in section 1 as equal).
- **Sponsors:** Kiro (1,000 credits per participant; spec-driven agentic IDE), Mobbin (3-month plan, for UI reference), Nebius (credits not confirmed).
- **App name:** **Sanad** (سند). It means "support", something to lean on. In hadith study the *sanad* is the chain of narrators that proves a report is true, which matches the signed, chain-checked bulletins. The folder stays `GOTONG`. Tagline: TODO.
- **Package:** `my.sanad.app`.
- **Deadline:** within 1 week (exact date TODO). Build order: M0 → M1 → M3 → M2, then Gemini, then the rest.
- **Priority:** build the app first. The demo video is the other deliverable; the deck and market research come later.
- **AI:** Gemini, behind a switch, added after the three core modules. The free-text parser sits behind one small interface. The API key stays out of the repo.
- **Cloud sync:** none for now. Offline + QR hand-off only; no Firebase.
- **Scope:** not flood-only. Each crisis is an **event** with a type. Needs, centres and bulletins belong to an event. The user picked all four kinds of situation:
  - **Natural disaster:** flood, landslide, storm, haze, earthquake, tsunami.
  - **Local emergency:** fire, power or water cut, building damage, missing person, other.
  - **Everyday help** (a smaller part, since the track is about crises): neighbour help, such as someone sick, elderly people living alone, families needing food.
  - New kinds of need to match: Search, Power, Care, Clean-up. New skills: Generator, Car. The "Ask for help" form lists the needs most likely for the crisis type first.
- **Demo story:** two fictional crises in Melaka: the main flood ("Sungai Rimbun") and a second, small local emergency (a house fire) to show Sanad is not flood-only.
- **Languages:** English, Malay and Arabic, with right-to-left layout for Arabic. Build in English with every string going through one lookup, then add Malay and Arabic. A native speaker should check the translations (TODO verify).
- **Team:** the user is building alone, so keep the scope realistic for one person.
- **Not known yet:** the exact deadline date (assume about 23 Dec 2026) and the judging criteria (treat the five in section 1 as equal).
- **2026-12-17, from the user** (details in NEEDS.md):
  - The demo is shown on the emulator screen, not on real phones. The QR hand-off uses two emulators side by side.
  - Mesh sync (M4) is cut to the roadmap.
  - Malay and Arabic cover the demo path only.
  - Build with Claude Code; no Kiro work.

---

## 0. Who, what, and how to work

### The team and the background
- **Team:** Five Guys, from FAIX at UTeM (Universiti Teknikal Malaysia Melaka), Malaysia.
- **Earlier project:** AWASBOT ("Scam stops here."), a Flutter Android anti-scam app built for HackAI 2026, Track 03 (Scam Defence & Awareness).
  - Local code: `C:\Users\Asus\Downloads\KANTOI\app`
  - Private repo: `itzjayden04/awasbot-src`
  - Public repo: `itzjayden04/awasbot`
  - Reuse its patterns: Flutter + Kotlin Android services, a rule engine used before any AI, a visible agent step log, privacy controls, an honest limits page.
- **This project:** a new hackathon entry with a different theme, and the goal is a **complete mobile app**.

### Working rules (from the user, carry them over)
- **Commit identity:** `NEOHXY <214809067+NEOHXY@users.noreply.github.com>`, with no AI co-author trailer in commits.
- **Pushing:** only when the user asks. Never push edits without asking.
- **Writing:** short plain words in the UI and docs. The user prefers a clean UI with few descriptions, and has rejected loud restyles before (Century Gothic or teal themes, for example).
- **Facts:** never invent statistics, user counts or testimonials. A number that hasn't been checked gets a `TODO verify` label. All demo data must be clearly fictional.
- **Verification:** test on the Android emulator before saying something works.

### Emulator facts (same machine)
- **AVD:** `Medium_Phone`
- **Start the emulator:**
  `"$LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -avd Medium_Phone -no-snapshot-load`
- **adb:** `"$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"`
- **Pattern that works:** start the emulator, wait for `sys.boot_completed`, install and launch the app, wait about 45 s, then take a screenshot with `screencap`.
- **Known issues:**
  - "device unauthorized": run `adb kill-server` then `adb start-server`.
  - "Can't find service: activity": the emulator is still booting, so wait.
  - The first launch can sit on the splash screen for about a minute. Force-stop the app and relaunch.

---

## 1. The track brief

**Track: Community-Led Crisis Response**
> Build tools that help communities coordinate relief and support each other in an emergency.

Example ideas from the organisers:
1. Help volunteers and people in need find each other in the first hours of a flood.
2. Track donations and supplies so nothing is duplicated or lost between relief groups.
3. Share verified updates in places where the signal is weak or goes down.

**Problem in one sentence:** in the first hours of a disaster, people who need help and people who can give it can't find each other, supplies get duplicated or lost, and rumours spread faster than facts.

**Key words in the brief:**
- *Community-led* means peer-to-peer and neighbour-to-neighbour, not only top-down from government.
- *Coordinate* means shared status (open → claimed → done), not just chat.
- *Weak signal* means the app must be offline-first.

**Judging criteria:** not known yet. Ask the user for the weights. Until then, assume Technical, Problem relevance, Impact, Innovation and Presentation. Every feature must name the criterion it serves.

---

## 2. Product summary

- **Name:** GOTONG, from *gotong-royong*, the Malay idea of community mutual help. Tagline (draft): "Help finds help."
- **One sentence:** GOTONG is an offline-first community crisis app that matches people in need with nearby volunteers, tracks relief supplies across groups, and spreads cryptographically verified updates phone to phone when the network is down.
- **First market:** Malaysian monsoon floods (East Coast and Klang Valley). Target region for the demo: Melaka and Johor (TODO: confirm with the user).
- **Platform:** Android first, built with Flutter. A small web dashboard for coordinators is a stretch goal.

### The three core modules (one per example idea)

| # | Module | Track idea it answers |
|---|---|---|
| 1 | **Help Board** | Volunteers and people in need find each other |
| 2 | **Supply Ledger** | Donations and supplies tracked, nothing duplicated or lost |
| 3 | **Verified Bulletins** | Verified updates where the signal is weak or down |

---

## 3. Feature specification

### 3.1 Help Board (MUST)
- **Post a need.** Category (Rescue, Food, Water, Medical, Shelter, Transport, Other), number of people, priority flags (elderly, disabled, pregnant, child, medical condition), location (GPS or a pin on the map), a short note and an optional photo. Target: posting takes under 30 seconds.
- **Post an offer.** Volunteer capabilities (boat, 4x4, lorry, medic, cook, strong hands, shelter space), radius and when available.
- **Board views.** A map view and a list view, sorted by urgency score, then distance.
  - Urgency score is rule-based: category weight + priority flags + age of the need.
- **Status flow:** `open → claimed (by volunteer) → on the way → done`, or `cancelled`. Every change is timestamped, with who made it.
- **Matching.** Suggest the top 3 volunteers for each need, by capability, distance and availability. Notify volunteers about needs that match them.
- **Duplicate detection.** The same location within about 50 m plus the same category within 2 h asks "Is this the same request?" before posting.
- **"Check on neighbour".** Pre-register vulnerable people (opt-in) so volunteers can check on them.

### 3.2 Supply Ledger (MUST)
- **Relief centres:** name, location, managing group (mosque, NGO, JKM, school) and contact.
- **Inventory per centre:** item, unit, quantity on hand, quantity needed. Standard item list: water (bottles), rice (kg), instant food, baby formula, diapers, sanitary pads, blankets, medicine kits, clothes by size, and so on.
- **Donation lifecycle:** `pledged → in transit → received`, or `cancelled`. Each donation has a donor, items, the target centre, and a code (QR) checked on receipt so nothing is lost.
- **Cross-group view:** a shortage and surplus table across all centres. Suggest transfers when Centre A has surplus X and Centre B lacks X.
- **Duplicate pledge warning:** when a pledge would oversupply an item at a centre, suggest another centre.
- **Audit trail:** every change to stock is logged, so stock can be reconciled.

### 3.3 Verified Bulletins (MUST)
- **What a bulletin holds:** title, body, category (road closure, evacuation, shelter open, water level, aid distribution, warning), area, created-at, expires-at, author ID and signature.
- **Who can sign:** coordinators hold an **Ed25519** key pair. A root organiser key (the event admin) signs coordinator certificates.
- **Checking offline:** every phone carries the root public key, so the app checks the chain with no internet.
  - A valid chain shows a "Verified by <name, organisation>" badge.
  - A missing or bad signature shows a red "Unverified — do not forward" label.
- **Offline spreading:**
  - **QR hand-off.** One bulletin or a bundle is compressed and shown as a QR code (or a series of QR codes); another phone scans it. This MUST work in airplane mode.
  - **Nearby mesh.** Google Nearby Connections (Bluetooth / Wi-Fi Direct) syncs records with nearby phones in the background (SHOULD).
  - **SMS fallback.** A compact text form with a short signature reference (COULD).
- **Expiry:** expired bulletins grey out and stop being relayed.

### 3.4 Supporting features
| Priority | Feature | Notes |
|---|---|---|
| SHOULD | **I'm Safe check-in** | One tap sends status and location to chosen family contacts by SMS, plus a mesh broadcast |
| SHOULD | **SOS button** | Opens the phone's SMS app with 999 / 112 and GPS coordinates already filled in. GOTONG never claims to replace emergency services |
| SHOULD | **Trust levels** | Verified coordinator > known volunteer (vouched for by a coordinator) > new user. Shown as a badge on posts |
| SHOULD | **Scam-safe donations** | Only verified groups can show donation or bank details. Warn about donation appeals from unverified sources (AWASBOT know-how) |
| COULD | **AI request parsing** | Gemini Flash turns free text ("mak saya 80 tahun tak boleh jalan air paras lutut", "my mother is 80, can't walk, water at knee level") into a structured need: Rescue, high priority, 1 person, mobility. The user confirms it before posting. Optional: the rule-based form works without AI |
| COULD | **AI bulletin summary** | "What's happening in my area": a summary of verified bulletins only |
| COULD | **SMS gateway** | People without smartphones text `HELP FOOD 4 <place>` and it becomes a need. The demo uses one Android phone as the gateway, or Twilio |
| COULD | **Coordinator web dashboard** | Needs map, supply gaps, bulletin composer |
| COULD | **Languages** | Malay, English, Chinese, Tamil. Start with Malay and English |
| COULD | **Voice input** | Speech to text for the need's note |
| WON'T (now) | Flood prediction, professional SAR command systems, payments | Link to official sources instead (NADMA, JPS publicinfobanjir, MetMalaysia) |

### 3.5 Privacy and safety
- **Location:** stored only as accurate as needed. A precise location shows only to volunteers who claimed the need; the public board rounds it to about 200 m.
- **Phone numbers:** hidden until a need is claimed.
- **Data controls:** download my data, delete my data, auto-delete needs 30 days after "done".
- **Tracking:** no tracking or ads SDK.
- **Limits page:** an honest page covering mesh range, how far key-based trust can be relied on, and "not a replacement for 999 / Bomba" (the fire and rescue service).

---

## 4. Market need and competitors

Fill in a competitor table in the same format as AWASBOT's competitive analysis: Competitor [Country] | Selling point | Business model (+ main market) | Limitations | GOTONG: covered / improve. Then add a features comparison marked 🔴 (they have it, we don't) / 🟢 (only we have it), with an appendix.

**Competitors to research and confirm:**

| Competitor | Type | Likely limit (verify) |
|---|---|---|
| WhatsApp / Telegram groups | Chat | No structure, no status, requests get buried, no verification, needs internet |
| Government flood apps and portals (NADMA alerts, JPS publicinfobanjir, JKM / MyBayu, etc.) | Top-down | Broadcast only, no peer coordination, needs internet |
| Google SOS Alerts / Crisis Map | Information | Read-only, needs internet |
| Zello | Push-to-talk | Voice only, no relief logic |
| Bridgefy / Briar | Offline mesh messaging | No relief workflow, no supply tracking, no coordinator verification |
| Sahana Eden | Open-source disaster management (NGO) | Web-first, heavy to set up, not offline-first on phones |
| Ushahidi | Crowdsourced crisis mapping | Reporting and mapping, weak volunteer matching and supply tracking, needs internet |
| Google Forms / spreadsheets used by relief groups | DIY | Duplicates, no live status, data lost between groups |
| MERCY Malaysia, Red Crescent, NGO tools (if any) | Organisation-run | Internal only, not community-wide |

**Expected gaps GOTONG closes:**
1. No single tool combines matching, supplies and verified updates.
2. Almost nothing works with no signal.
3. Updates have no proof of who sent them.
4. There's no supply view across groups.
5. People without smartphones are excluded.
6. Fake donation appeals during disasters.

**Market facts to look up:** fetch the real pages and cite them; mark anything unconfirmed.
- Damage, displacement and deaths from the Malaysian floods of Dec 2021 – Jan 2022 (DOSM / NADMA reports).
- Recent annual flood figures (2023 – 2026), including evacuees and relief centres (PPS) opened.
- Phone ownership and Android share in Malaysia (Android was 55.2% of mobile traffic in Sep 2026, per the AWASBOT research).
- Cases of telco outages during floods, and of fake donation scams during floods.

---

## 5. Technical architecture

```
Flutter app (Android)
 ├─ UI: Help Board · Supply Ledger · Bulletins · Me (I'm Safe, settings, limits)
 ├─ Domain: urgency rules, matching, duplicate detection, transfer suggestions
 ├─ Local DB (drift / SQLite) ← source of truth, works offline
 ├─ Sync engine: record log with id + version + last-writer-wins / CRDT counters for stock
 │    ├─ Cloud: Firebase Firestore (when online)  [needs user's Firebase project]
 │    ├─ Nearby Connections mesh (Kotlin plugin or nearby_connections package)
 │    └─ QR bundle export/import (qr_flutter + mobile_scanner, gzip + base64, multi-QR)
 ├─ Crypto: Ed25519 (package: cryptography) for bulletin + coordinator certs
 ├─ Maps: flutter_map + OpenStreetMap, cached tiles for demo area
 └─ Optional AI: Gemini Flash (request parsing, summary) behind a feature flag
```

### Data model (first draft)
- `User { id, name, phone?, role(user|volunteer|coordinator|admin), trustLevel, publicKey? }`
- `Need { id, category, people, flags[], lat, lng, note, photo?, status, createdBy, claimedBy?, createdAt, updatedAt, version }`
- `Offer { id, capabilities[], radiusKm, availableUntil, lat, lng, userId, version }`
- `Centre { id, name, lat, lng, group, contact }`
- `StockItem { centreId, itemCode, unit, onHand, needed, updatedAt }`
- `Donation { id, donor, centreId, items[{itemCode, qty}], status, code, createdAt, version }`
- `Bulletin { id, title, body, category, area, createdAt, expiresAt, authorId, authorCert, signature }`
- `CoordinatorCert { coordinatorId, name, org, publicKey, issuedBy, signature, expiresAt }`
- `ChangeLog { recordType, recordId, version, actorId, timestamp, diff }`: the audit trail and what gets synced

### Sync rules
- Every record has a UUID and a `version` (a Lamport clock or `updatedAt` + device ID).
- **Merging copies of a record:** the higher version wins. Status changes only move forward (done can't go back to open without an explicit reopen).
- **Stock:** quantities are stored as a sum of change events (+/−), not one overwritten number, so offline edits merge with no loss.
- **Bulletins:** never modified, only added. A new bulletin can replace an old one with a `supersedes` field.

### Suggested packages (check the latest versions)
- `drift`, `sqlite3_flutter_libs`: the local database
- `flutter_map`, `latlong2`, `geolocator`: maps and location
- `cryptography`: Ed25519 keys and signatures
- `qr_flutter`, `mobile_scanner`: making and scanning QR codes
- `nearby_connections` (or a Kotlin Nearby plugin): the mesh
- `firebase_core`, `cloud_firestore`: cloud sync (optional)
- `url_launcher`: SMS and phone intents
- `uuid`, `archive` (gzip)
- `google_generative_ai` or the REST API: Gemini (optional; keep the key out of the repo)

---

## 6. Build order (milestones)

**M0 — Setup**
- Create the Flutter project in `C:\Users\Asus\Downloads\GOTONG\app`, package `my.gotong.app` (TODO: confirm with the user).
- Initialise git.
- Add a theme: calm and clean, with big tap targets.
- Bottom navigation: Help · Supplies · Updates · Me.

**M1 — Help Board (local only)**
- Data model, drift database, post-need and post-offer forms.
- List view and map view, urgency sorting, the claim → done flow.
- Duplicate check.
- Seed demo data: a fictional flood in a Melaka area, with about 40 needs and 15 volunteers.

**M2 — Supply Ledger**
- Centres, inventory, the donation lifecycle with QR receipt.
- Shortage and surplus view, transfer suggestions, duplicate pledge warning.

**M3 — Verified Bulletins + QR relay**
- Key generation, coordinator certificates, signing and checking.
- Badges, export and import of QR bundles, expiry.
- Test it all in airplane mode.

**M4 — Sync**
- A change log, then Nearby mesh sync between 2 devices or emulators.
- Optional Firestore sync when online (needs the user's Firebase project).

**M5 — Supporting features**
- I'm Safe, the SOS intent, trust levels, the limits page, privacy controls.

**M6 — Optional AI and extras**
- Gemini request parsing (the user confirms it before posting).
- Bulletin summary, Malay language, SMS gateway prototype.

**M7 — Proof and polish**
- Unit tests: urgency rules, matching, duplicate detection, merging, signature checks.
- Widget tests: post a need, claim it.
- A simulated flood with 100 needs and 30 volunteers: measure match time and coverage.
- Polish the demo path and record screenshots.

**If time runs short, build in this order:** M1 → M3 (QR plus verification) → M2. Everything else goes on the roadmap slide.

---

## 7. Proof and evaluation
- **Unit tests:** cover every rule and the merge logic. Signature tests must include tampered bulletins (a changed body, a wrong key, an expired certificate).
- **Simulation script:**
  - Seeded random needs and volunteers.
  - Report the percentage of needs matched within N minutes, the average distance, and the duplicates caught.
- **Offline demo:** 2 emulators or phones in airplane mode exchange a bulletin by QR, and the badge stays Verified. A tampered copy shows Unverified.
- **Honest limits** (record them in the app and in the README):
  - Mesh range is about 30–100 m per hop.
  - Trust depends on who issues the coordinator keys.
  - GPS errors happen.
  - Not a replacement for 999.
- **Numbers:** label every number with its test conditions, and never present simulated numbers as real-world results.

---

## 8. Demo script (target 3 minutes, works offline)
1. **The story:** a flood hits Kampung X (fictional) and the phone towers go down.
2. **A family posts a need** (Rescue, 2 elderly, rising water). It appears at the top in red.
3. **A boat volunteer** gets the match, taps "I'll go", and the status changes to claimed.
4. **The coordinator signs a bulletin** "Jambatan X ditutup" ("Bridge X closed"). It goes to a second phone by QR in airplane mode and shows Verified by Ketua Kampung (the village head).
5. **A fake bulletin** shows "Unverified — do not forward".
6. **The Supply Ledger** shows Centre A with surplus water and Centre B with a shortage. Accept the suggested transfer, then scan the receipt QR.
7. **I'm Safe:** one tap.
8. **Close:** the limits page, then the roadmap.

---

## 9. Pitch outline
1. The problem: a flood story, WhatsApp chaos, real figures (cited).
2. Live demo of the three modules.
3. Offline and verification: airplane mode on stage.
4. Architecture: offline-first, the sync merge rules, the signature chain.
5. Competitor gaps table.
6. Impact and partners: JKM, NADMA, MERCY Malaysia, mosques, rukun tetangga (neighbourhood watch), universities.
7. Limits and roadmap: iOS, the SMS gateway, more languages, other disasters (landslides, haze, fire).

**Deliverables:** a one-sentence summary, a pitch deck, a demo video, an installable APK on a GitHub release, and a README with an "Honest limits" section.

---

## 10. Open questions for the user
Answered on 2026-12-16: see "Decisions" at the top. Still open:
- Exact deadline date, and the judging criteria with their weights (the user doesn't have them yet).
