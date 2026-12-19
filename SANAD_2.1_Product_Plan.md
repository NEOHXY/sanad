# SANAD 2.1 — Product Plan and Crash SOS Pilot

**Team discussion draft | 19 December 2026 | Conf Muslim Hack 2026 — Community-Led Crisis Response**

**Tagline (proposed):** One Community. One Network. No One Left Behind.

## What changes for the team

Crash SOS extends Safety Journey. A driver starts a monitored trip while online. If the phone later falls silent, the server can ask a trusted contact to check on the driver using the last location it received. The contact can request help through the existing incident workflow. A coordinator can then arrange support and open a separate medical aid request with consent.

**Build first** — Demonstrate one trip, one missed check-in and one contact response using synthetic data. Keep the offline QR handoff as a separate recovery path. A single incident ID links both paths.

**Source of truth** — [NEOHXY/sanad](https://github.com/NEOHXY/sanad) governs implementation. This proposal merges SANAD 2.0 with crash-sos-plan.md v0.1. The latest repository revision could not be checked. Reconcile the proposed changes with the current branch before coding. No implementation or live test is claimed.

## 1. Product direction

Sanad (سند) is an offline-capable humanitarian coordination platform connecting citizens (Rakyat), volunteers, NGOs and authorised government or healthcare organisations. It covers prevention, emergency response, healthcare access, donations, social assistance and recovery. Its distinctive value is trustworthy information and resilient communication linked to a complete aid-delivery workflow.

This proposal updates the existing PLAN.md; it is not a claim that new features are implemented. Preserve the Flutter Android application, package `my.sanad.app`, existing workflows, and English/Malay/Arabic localisation. Keep crisis response central; everyday assistance is complementary. No additional hardware is available and the new build target is one day. Remote monitoring introduces a backend dependency. Keep local SOS and QR available if the team retains a local-only build.

## 2. Historical baseline from the 2.0 plan

The supplied README.md, FEATURES.md and PLAN.md describe a local-first Flutter app with Help Board, helper skill/distance matching, call-note triage, Ed25519 signed bulletins, QR sharing of bulletins/keys/centres/pledges, supply ledger and receipt codes, SOS and I'm Safe SMS composer, GPS/Plus Codes, medical profile, offline safety tips, optional Gemini and local keyword parsing. Existing crisis types include natural disasters, local emergencies and everyday help. Medical information currently stays on the phone. Preserve these privacy protections.

Known gaps: no accounts or server; needs and helper offers are not shared across phones; QR does not yet carry help requests; no mesh; SMS requires user action and cellular service; new map areas require connectivity; emulator-only testing. The original plan explicitly deferred mesh and cloud sync. The following is a proposed change, not an audit of running code.

## 3. Inspiration matrix — all nine previously identified projects

| Project / reported recognition | Complementary contribution to Sanad |
|---|---|
| SMART ADRA — ASEAN AHAckathon 2021 winner | Centralised needs assessment, NGO coordination, logistics and QR aid verification |
| SafeLink — reported BeSmart Hackathon second place | Offline phone relay, store-and-forward, local risk classification |
| iCalamity — AngelHack Davao 2013 winner | Family safety, SMS fallback and last-known location |
| ISDApp — NASA Space Apps 2018 Galactic Impact | Proactive warnings for low-connectivity communities |
| A-Prometheus — NASA Space Apps 2023 Mountain View local winner | Hazard-aware maps and evacuation planning |
| SecureEscape — UCL humanitarian AI hackathon first place | AI-assisted evacuation guidance |
| AISOS — UCL humanitarian AI hackathon third place | Emergency assistant and healthcare resource navigation |
| Enlist — AngelHack Davao 2013 reported second place | Volunteer skills, availability and coordination |
| Padayon — ASEAN HELiX iPITCH awards | Donation-to-need matching and equitable distribution |

These are design inspirations, not copied implementations or a verified exhaustive inventory of each project. SafeLink's placement is team-reported; Padayon is an innovation pitch competition. Prior research links are provided in section 12 for team verification.

## 4. Integrated architecture

| Area | Responsibility | Handoff |
|---|---|---|
| Rakyat | Start a trip, request help, confirm safety, volunteer or donate | Driver receives a monitoring receipt and can see whether a request reached anyone |
| Trip monitoring | Store recent heartbeats, evaluate timeouts and record cancellations | A named contact sees a check-in request or a possible incident |
| Organisation | Review referred incidents, assign qualified responders and coordinate aid | Citizen sees acknowledgement, assignment and resolution separately |
| Shared intelligence | Suggest categories, volunteers and supply allocations | People confirm sensitive decisions. Timers run independently of Gemini |
| Communication and trust | SQLite, QR, SMS composer, optional relay, backend receipts and signed updates | Reconcile by incident ID. Keep trip history out of public feeds |

Lifecycle: Prevent → Prepare → Detect → Communicate → Verify → Coordinate → Rescue → Care → Distribute → Recover → Account.

## 5. Rakyat portal — product requirements

| Module | Requirements |
|---|---|
| Universal SOS | One-tap manual SOS; accident, flood, fire, landslide, medical emergency, missing person, personal threat and other crisis types; GPS/time, victim count, description, emergency contact, delivery and response status; private cases for sensitive threats. Preserve 999 call option. |
| Safety Journey & Family Circle | Opt-in Crash SOS driving mode, monitoring status, cancellation, destination, planned route, expected arrival, check-in, last-known location, I'm Safe, overdue alert and missing-person referral. |
| Crisis map & early warning | Verified warnings, hazard zones, closures, hospitals, relief centres, assembly points, cached maps; advisory evacuation routes only with suitable data. |
| Healthcare & protection | Local medical ID, offline first-aid content, medical transport, medicine and treatment assistance, medical financial aid, insurance/Takaful coverage records and claim/referral guidance; no actual insurance adjudication. |
| Social assistance | Food, financial, shelter, education, disability, elderly, family, transport and recovery assistance; submit, track and respond to requests for more information. |
| Volunteer | Skills, availability, service radius, qualification, task acceptance, progress, contribution history and QR delivery proof. Citizens can both seek and provide help using one account. |
| Donation | Verified campaigns, money and goods pledges, recommended shortages, receipts, allocation records and progress. Demo money transactions only until authorised payment integration. |
| Updates & profile | Signed announcements, language settings, case history, consent and privacy controls. |

## 6. Organisation portal — product requirements

Use the same app with separate role-based navigation. NGO coordinator manages aid, campaigns and volunteers; authorised government officers manage official warnings and professional response coordination; healthcare organisations handle authorised medical referrals. These are prototype roles, not actual government partnerships.

| Module | Requirements |
|---|---|
| Command centre | Referred trip alerts, last contact time, location age, rule explanation, incoming SOS, priority, delivery status, verification, assignment, incident timeline and resolution |
| Volunteer operations | Verify qualifications, recommend eligible helpers, assign tasks, monitor acceptance and completion |
| Aid applications | Review, request information, approve/reject with reason, refer, fulfil and close |
| Medical aid | Review consented requests, refer to relevant schemes, approve assistance or create verified fundraising campaign |
| Resources | Relief centre inventory, shortages, transfer suggestions, pledges, allocation and QR receipt |
| Donations | Campaign verification, targets, recorded contributions, allocation ledger and reconciliation |
| Crisis map & warnings | Manage hazards, closures, shelters and signed announcements |
| Governance | Organisation verification, access control, audit log, aggregate reports and privacy-safe dashboards |

## 7. Offline communication and safety design

| Channel | Condition and behaviour |
|---|---|
| Internet | Upload to shared backend; acknowledge only after server persistence |
| SMS | Cellular signal required; retain user-confirmed composer to trusted contacts; do not assume 999 accepts SMS |
| Nearby/Bluetooth | Compatible nearby phones with permissions; optional direct relay prototype, not guaranteed multi-hop or background delivery |
| QR | Another person scans an emergency packet and later uploads it; no automatic rescue when alone |
| Local queue | Persist when no channel is available; retry on reconnect; display Not delivered clearly |
| Safety Journey | Server monitors a previously uploaded trip deadline; sends overdue alert to authorised contact if configured; not real-time accident detection |
| LoRa / satellite | Future hardware and service integrations only |

Emergency packet: unique incident ID, event ID, type, timestamp, location and accuracy, priority, minimal description, expiry, origin and authentication metadata. Avoid exposing medical details or private addresses to relay devices; use encrypted payloads where implemented. Deduplicate by incident ID, limit relay hops, retain separate states for locally saved, relayed, server received, acknowledged by coordinator and dispatched. Never imply a rescue is underway merely because a message was relayed.

**Hard limit:** With no cellular service, no internet, no nearby compatible device and no satellite hardware, a phone cannot transmit a new SOS. Safety Journey only provides an indirect overdue alert if activated online beforehand. GPS may still obtain a fix but cannot transmit it.

### 7.1 Crash SOS inside Safety Journey

1. **Start online.** The driver selects a consenting contact, sets an arrival deadline and grace period, and enables location sharing for this trip. Show “Monitoring active” only after a server receipt. Otherwise show “Local only” with retry and manual SOS. Vehicle Bluetooth or speed above 15 km/h may suggest driving mode. Neither starts tracking without consent.
2. **Report during the trip.** Try a heartbeat every 5 seconds. Include trip ID, sequence, capture time, available coordinates and accuracy, speed in km/h, heading, peak acceleration in g, battery and signal quality. The server records receipt time. Keep missing readings unknown. Discard stale or out-of-order reports for live decisions.
3. **Check a possible impact.** A peak above 4 g triggers an immediate best-effort event upload and a 30-second visual and audible prompt. Offer “I’m safe” and “Get help now”. Send cancellation immediately and show “Cancellation pending” until acknowledged. An offline cancellation may arrive after the family alert. Manual SOS bypasses the timer.
4. **Monitor independently.** A server worker evaluates active trips every 10 seconds in the prototype. A stopped app cannot run this worker. Use a controllable clock for demos if a hosted scheduler is unavailable. Show the last received location, accuracy, time and age. Never infer an exact crash site from a stale fix.
5. **Escalate and close.** Notify only the opted-in test contact. Record contact acknowledgement separately from safety confirmation. Offer “Reached driver”, “Unable to reach” and “Request coordinator review”. Forward only authorised details to an assigned coordinator. A human decides on further action. There is no automated emergency call or government integration.

### 7.2 Proposed decision rules

All numbers are unvalidated demo assumptions from v0.1. Use simulated journeys only. High and medium describe review priority, never a confirmed crash or measured probability. Evaluate elapsed time on the server at the first worker tick on or after the threshold.

| Rule | Evidence available to the server | Result |
|---|---|---|
| R1 • Possible impact | Fresh impact event received and no matching cancellation received within 30 seconds of receipt | High priority contact check. Explain that the driver may have lost connectivity |
| R2 • Abnormal motion then silence | Last valid pre-event speed above 40 km/h AND (peak above 4 g OR abrupt slowdown) AND no fresh report for 60 seconds | High priority check even if the separate impact packet was lost. Use a scripted slowdown flag until calibrated |
| R3 • Unexplained silence | Last speed above 40 km/h, normal battery and signal, no report for 3 minutes | Medium priority welfare check only |
| R4 • Battery below 10% | Low battery before silence without impact evidence | Mark possible power loss. Defer R3 and retain arrival check |
| R5 • Expected coverage gap | Weak prior signal or a known tunnel or coverage gap without impact evidence | Reassess ordinary silence at 10 minutes. Preserve the agreed arrival check |
| R6 • End or stationary | Server acknowledges End Trip, or vehicle was stationary for 5 minutes before silence | End Trip closes normal monitoring. Stationary alone pauses ordinary driving alerts and preserves the arrival check |

**Conflict handling.** Manual SOS remains independent. A confirmed cancellation closes the matching alert episode. R1 and R2 outrank battery, coverage and stationary hints. If both fire, update one record. For ordinary silence apply R6, R4 and R5 before R3. If evidence is missing, retain the agreed arrival deadline plus grace period. An unresolved high-priority alert requires explicit resolution. Reconnecting alone does not close it.

**Contact example • fictional data**

> Please check on Sam. The phone stopped reporting after a sudden slowdown. Last update at 10:05 MYT near the demo checkpoint, accuracy ±35 m. A crash has not been confirmed. Please acknowledge and try to reach Sam.

Use an in-app test inbox by default. Optionally use a private Telegram test chat or a configured server SMS provider. A phone SMS composer cannot send once that phone is offline or damaged. Include a private map link only when a valid fix and consent exist. If a notification fails, show failed delivery and retry once per unique alert operation. Send a correction when a late safety confirmation arrives.

## 8. Intelligence, trust and privacy

| Engine | Proposed implementation |
|---|---|
| Emergency understanding | Existing Gemini opt-in and local keyword parser; user confirms extracted facts |
| Risk assessment | Explainable rules / optional fuzzy scoring; manual SOS never blocked by low score |
| Crash detection | Experimental sensor fusion (impact, speed change, rotation, inactivity); cancel countdown for suspected automatic events; no reliability claim |
| Volunteer matching | Eligibility and safety gates first, then skill, distance, availability and experience scoring |
| Donation matching | Prioritise verified shortage, urgency, suitability, expiry and transport constraints |
| Duplicate detection | Unique IDs and idempotent writes; human review of suspected duplicate aid |
| Evacuation | A*/Dijkstra with reliable hazard data; advisory only |
| Trust | Preserve Ed25519 offline verification, trusted key distribution, expiry and revocation design; signature proves origin/integrity, not factual truth |

Keep medical ID local by default. Obtain explicit consent for any necessary sharing; restrict sensitive cases to authorised staff. Backend-enforced roles, least privilege, encrypted transport, audit trail and minimal retention are required before real deployment. Do not expose Gemini keys or sensitive data. AI does not diagnose, decide aid eligibility or replace 999/Bomba. Untrained volunteers must not be sent into hazardous rescue operations.

## 9. Data and workflow integration

Proposed shared entities: users, organisations, memberships, crisis_events, incidents, aid_requests, volunteer_profiles, assignments, relief_centres, inventory, campaigns, donations, allocations, receipts, bulletins, journeys, message_queue and audit_events. Use UUIDs, event/organisation scope, timestamps and server-side permissions. Keep SQLite as offline source of pending writes; use idempotent sync and explicit conflict handling.

Incident: saved locally → received → acknowledged → assigned → accepted → en route → assistance provided → resolved (or cancelled). Aid: submitted → under review → more information / approved / rejected → allocated → delivered → closed. Donation: pledged → received (verified) → allocated → distributed → reconciled. Financial demo records must be labelled simulated.

### Trip records and privacy

| Record | Minimum data and behaviour |
|---|---|
| Journey | Owner, contact consent, deadline, grace period, monitoring receipt, active or ended state |
| Heartbeat | Trip and sequence, timestamps and readings. Only a fresh report updates the live state |
| Alert episode | Trip ID, episode ID, incident ID, rule reasons, deadline, acknowledgement, cancellation and resolution |
| Delivery attempt | Episode, recipient, channel, action and result. Deduplicate retries and allow a distinct correction |

Reuse the incident ID across impact and QR reports when available. If the server created an alert while the phone was unreachable, reconcile by trip and episode before creating another case. Ask for review when ambiguous. Never merge unrelated manual requests automatically.

Collect only during active trips. Keep precise locations out of public lists, donor views, general volunteer screens and QR relays. Use fictional coordinates for demonstrations. Delete test trip data after the demo. Decide retention, access logging and contact revocation before a pilot.

## 10. One-day implementation plan

Keep Flutter and SQLite. Reuse any backend already present in the current repository. If none exists, select one shared test backend and a separate timer worker. The standalone PWA proposed in v0.1 is optional for simulation. Avoid maintaining two apps for the demo.

| Time | Priority and work | Done when |
|---|---|---|
| 0–1 h | P0 • Check branch, baseline and demo roles | Existing features open and test data is isolated |
| 1–3 h | P0 • Trip start, synthetic heartbeat and server receipt | Second client sees a fresh fix. Offline start stays local |
| 3–5 h | P0 • R1, R2, R4, cancellation and contact inbox | Worker continues after client closes. Duplicate events produce one alert |
| 5–7 h | P0 • Coordinator referral and offline QR import | Authorised coordinator acknowledges one incident. Retry creates no duplicate |
| 7–8 h | P1 • R3, R5, R6 and arrival timer | Scripted checks distinguish ordinary silence from possible impact |
| 8–10 h | P0 • Regression tests, APK and rehearsal | Team can show working, simulated and deferred features separately |

**If only five hours are available**, demonstrate the first three blocks with a synthetic clock and test inbox. Reserve the last 30 minutes for testing. Label a local simulator explicitly. Without an independent worker, omit the claim that monitoring survives phone shutdown.

**Next priorities** — Restore the wider 2.0 demo sequence of volunteer dispatch, aid review, medical campaign, simulated donations and QR receipt. Then add private contact delivery, family check-ins, warnings and tested nearby relay. Keep existing bulletin verification and supply workflows intact.

**Later research** — Run consented shadow trials with no outbound alerts. Measure false alerts per 1,000 trips, missed labelled events, time to contact, location age and battery use. Evaluate adaptive sampling, compatible vehicle telemetry with independent power, professional review, traffic data partnerships and LoRa or satellite links separately. Real payments, insurance claims and emergency-service integrations remain outside this prototype.

## 11. Demo and acceptance tests

Use fictional data, a separate driver and contact view, and simulated sensor inputs. Do not stage a crash or contact real emergency services.

| Test | Input | Expected result |
|---|---|---|
| Offline start | No server receipt | Local only. No cloud protection claim |
| R1 cancellation | Impact at 0 s, cancellation received at 20 s | No contact alert at 30 s |
| R1 timeout | Impact received, no response | One possible-impact check at the first evaluation after the deadline |
| R2 shutdown | Last heartbeat shows 65 km/h and scripted abnormal motion, no impact packet. Close driver client | Worker alerts after 60 s of silence. Contact sees the last fix |
| Control | Close client at 65 km/h with normal motion, battery and signal | No R2 alert at 60 s. R3 check at 3 minutes if enabled |
| R4 and R5 | Repeat separately with 7% battery or a tunnel | Ordinary alert deferred. Repeat with an impact and verify R1 still runs |
| R6 and overdue | Compare acknowledged End Trip with a stationary trip still open | Only the open trip retains its arrival check |
| Late cancellation | Disconnect before cancellation, reconnect after notification | One correction, retained audit history, no duplicate dispatch |
| Delivery failure | Disable test channel or omit GPS | Show failure or location unavailable. Never fabricate receipt or coordinates |
| Recovery | Import QR twice, reconnect, acknowledge and assign | One incident, accurate status, no private medical data exposed |

Also test denied location permission, app restart, stale heartbeats, unauthorised access, altered bulletins and volunteer eligibility. Run the repository's current build and test instructions. Record which checks were simulated and which ran on real devices.

## 12. Reference links from prior research (verify before citing in submission)

- SMART ADRA: https://jaif.asean.org/en/news/winner-of-the-ahackathon
- SafeLink: https://devpost.com/software/safelink-btyvhk
- iCalamity: https://newsbytes.ph/2013/11/26/mobile-app-that-reconnects-families-after-disasters-tops-davao-hackathon/
- ISDApp: https://scitechanddigital.news/2019/02/17/philippines-inon-wins-nasa-space-apps-challenge-2018s-galactic-impact-award/
- A-Prometheus: https://www.minerva.edu/blog/minerva-university-team-wins-nasa-space-apps-challenge-in-mountain-view/
- SecureEscape and AISOS: https://www.ucl.ac.uk/engineering/news/2024/feb/ucl-hackathon-how-ai-can-assist-humanitarian-crisis
- Enlist: https://www.philstar.com/headlines/2013/11/26/1260985/app-reconnects-families-after-disasters-wins-davao-hackathon/
- Padayon: https://ahacentre.org/wp-content/uploads/2021/09/The-Column-Vol-75-REV-1-FA.pdf
- Nearby Connections: https://developers.google.com/nearby/connections/overview

## 13. Team decision required

Confirm the current repository baseline, remaining hours, independent worker availability and test contact channel. Decide whether to demo the five-hour pilot or the longer integrated workflow. Check competition rules before reusing external code. The nine design references remain part of the wider product plan. Crash SOS is a proposed extension to Safety Journey, with no new hardware required for the simulation.
