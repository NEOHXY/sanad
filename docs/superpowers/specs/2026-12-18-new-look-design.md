# Sanad's new look: design

Date: 2026-12-18. Status: waiting for the user's approval. Checked by a fresh reader against the code; its 12 questions were settled by the author and are folded in below.
Made with the brainstorming skill from obra/superpowers (MIT). After approval, a step-by-step plan follows in `docs/superpowers/plans/`.

## 1. Intent

The user found two iOS-style shots on Dribbble and asked to move Sanad's content onto that look:

- **Nixtio, "Local Social Network App Animation"** (dribbble.com/shots/24948359):
  - soft green, built around a map;
  - a sideways row of cards floating over the map;
  - a white bottom bar;
  - a profile page with three stat chips and outlined rows;
  - a donut chart and thin progress bars;
  - a green tab switch.
- **Outcrowd, "Social Activity Mobile App"** (dribbble.com/shots/26793884):
  - a white place chip at the top;
  - big pastel number tiles;
  - filter chips whose chosen chip is a dark pill;
  - a card that pops up over the map;
  - a plain sans-serif font.

Why: the new look is calmer and tidier, and reads well in a demo. The content and the flows stay the same.

**Approach picked by the user: "Main screens rebuilt."**
- The theme changes on every screen.
- Help, Supplies and Me are rebuilt to match the shots.
- Updates, Welcome, the forms, the detail pages, Take a call and SOS get the theme only.

The other two options were turned down:
- "Theme only" leaves the screens the judges see most looking the same.
- "Every screen rebuilt" would eat most of the week before the deadline.

## 2. Goals

1. One look across the app: Inter type, a white page, a green main button, a dark chosen chip and a white bottom bar.
2. **Help:**
   - The map stays full screen, with white chips on top.
   - A sideways row of request cards floats above the list sheet.
   - Two pastel tiles show real counts.
3. **Supplies:**
   - A green tab switch.
   - A ring showing how much of what is needed is covered.
   - A small ring on each centre card.
4. **Me:** a centred profile with three real counts and outlined settings rows.

## 3. Non-goals

These are out of scope:
- dark mode;
- photos of people or places;
- a search bar;
- the radar animation;
- inbox or chat;
- payments;
- scores such as "% explored".

Also out of scope:
- New features such as QR relay. They get their own design after this one.
- Rebuilding Updates, Welcome, the forms or the detail pages.

## 4. Anti-goals (never do)

- No stock photos of faces. They would look like real people. Use name initials and need-type icons instead.
- No made-up numbers. Every tile, ring and chip counts real data on the phone.
- No glass over the map. Both new shots use solid white there. The UI review's style row also said "no glass panels over maps"; DESIGN.md kept the glass then only because the old sample had it. So `Glass`, `GlassCircleButton` and the glass colours go once nothing uses them.
- Don't copy the designers' artwork, icons or text. Borrow only the layout and the mood.

## 5. Constraints

- Works offline. The font is bundled, never fetched.
- English, Malay and Arabic:
  - Every `t()` label has a row in `words.dart`.
  - New Malay and Arabic rows are marked TODO verify.
  - Arabic mirrors right to left.
  - Inter has no Arabic letters, so Arabic keeps using the phone's own Arabic font, as it does with Quicksand today.
- Text contrast is at least 4.5:1, and touch targets are at least 48 dp.
- Low power mode still works. The new surfaces have no blur at all.
- On Medium_Phone, at normal text size, with the sheet at its start height, the clear map band between the filter chips and the card row is at least 300 dp. Less is accepted at 1.3× text.
- This doc overrides DESIGN.md where they differ: the font, the bottom bar, the map chips and the cards. A short dated note is added at the top of DESIGN.md. DESIGN.md stays uncommitted.

## 6. The design

### 6.1 Theme (every screen)

**Type**
- Inter in four weights: 400 body, 500 labels, meta text and pills, 600 titles and buttons, 700 headlines and numbers.
- Retune the text theme, the kit helpers (`metaStyle`, `Pill`, chip and nav labels) and the button and chip themes. Leave weights in feature files unless they look wrong on the emulator.
- Static TTFs, one per weight.
- Source: the rsms/inter v4.1 release, under the SIL Open Font License.
- Quicksand and its licence are removed.
- The README credits Inter.

**Colours**

| Use | Colour |
|---|---|
| Page | White |
| Main button, chosen tab, switches | Green `K.accent #358625` |
| Green text | `K.accentInk` |
| Status | Unchanged |
| Chosen filter chip | `K.inverseSurface #1B2119` with white text |
| Pastel tile: open requests | Amber `#FBE9A6` |
| Pastel tile: helpers free | Green `#D9EFCB` |

Text on both pastel tiles is `K.onSurface`.

**Surfaces**
- On the white page: cards have radius 24, a 1 px hairline edge and no shadow.
- Radius 24 everywhere `K.rCard` is used. Dialogs and sheets keep their radius.
- A tinted card (`KCard(color:)`) has no edge and no shadow. `borderColor` replaces the hairline.
- Round buttons and the place chip get a hairline on the page and the soft shadow over the map.
- Over the map: white surfaces get the soft shadow and no edge.
- Settings rows are separate outlined rows: radius 18, at least 56 dp tall, with an arrow in a small circle on the far end.

**Chips**
- Pill-shaped.
- The chosen chip is dark with white text. This covers every chip: the Help filters, `SegmentPill` wherever it is used, and `chipTheme` (offer form, crisis sheet, centre page, update form, key sheet), with a white tick.
- Green is kept for the main button, switches and the Supplies `ViewSwitch` only.
- The others are white: with a hairline on the page, or with a shadow over the map.
- The count sits in a small circle, as today.

**Bottom bar**
- A solid white card, radius 32, with a soft shadow, floating above the content.
- Four tabs, each an icon with a label underneath.
- The chosen tab: a green icon on a pale green pill, with a green label.
- Other tabs are grey.
- The red SOS circle stays beside the bar, unchanged.

### 6.2 Help (rebuilt)

```
 (📍 Sungai Rimbun flood ▾)                (wifi)
 [● All 29 ][ Critical 2 ][ Urgent 20 ][ Helpers 8 ]
                    map + pins               (➤)
                                             (⤢)
 ┌──────────────┐ ┌──────────────┐ ┌───
 │ ▣ Medical  ● │ │ ▣ Rescue   ● │ │
 │ Needs insulin│ │ Car stalled, │ │   ← slides sideways
 │ 2.4 km · 1   │ │ 3.1 km · 5   │ │
 └──────────────┘ └──────────────┘ └───
 ╭──────────────── sheet ─────────────────╮
 │ Who needs help? 29                     │
 │ [  Offer help  ]                       │
 │ I need help · Take a call              │
 │ ┌ 29 open requests ┐ ┌ 8 helpers free ┐│ ← seen when pulled up
 │ Most urgent first …                    │
 ╰────────────────────────────────────────╯
 ╭──────────────────────────────────╮ (SOS)
 │ Help  Supplies  Updates  Me      │
 ╰──────────────────────────────────╯
```

**Top**
- The place chip is today's `EventChip`, restyled only: solid white with a shadow over the map. It keeps the crisis-type icon, the "Flood · Day 2" line and the Demo pill. The sketch above leaves them out for space.
- Connection is a white circle with a wifi icon.
- Below them are the filter chips: All, Critical, Urgent, Helpers, each with a count.

**Map buttons**
- "Go to my place" and "Show all" become white circles on the end side.

**Card row**
- Up to 5 cards slide sideways:
  - first `myActiveNeeds` (posted or taken by me);
  - then the most urgent open ones;
  - the filter applies to both groups, as it does to the pins;
  - no card appears twice.
- Each card shows:
  - a tinted icon tile and the need type's name;
  - the status icon and word in its colour (`needColor`, `needStatusLabel`). Never a colour dot alone, since DESIGN.md says no colour-only status;
  - the note on up to 2 lines. An empty note falls back to the title the pin label uses;
  - "distance · {people}" using `peopleText`.
- Cards are about 128 dp tall at normal text size and grow with larger text. Long text is cut off with "…".
- Tapping a card opens the same pop-up card as tapping its pin.
- The row is hidden when there are no cards, and when the Helpers filter is on.
- It rides just above the sheet's top edge and fades out as the sheet is pulled up past its start height.

**Pin label**
- The label over the most urgent pin stays, as solid white with the soft shadow. `labelSlide` and its test stay.

**Sheet**
- It starts lower than today, about 0.32 of the screen, so the map and the card row both show.
- At start height, each state shows its main action above the bottom bar. Both hero widgets stay as they are:
  - Helper, no offer: "Who needs help? {n}", "Offer help", and the "I need help" and "Take a call" links.
  - Helper with an offer: the "You are helping" card and "Take a call".
  - Need help: "What do you need?" (no count) and the red "Post a need". The category buttons sit just below the fold.
- When pulled up, the pastel tiles show first:
  - the "open requests" tile sets the filter to All;
  - the "helpers free" tile sets it to Helpers.
- "Helpers free" counts active offers whose helper is on no request now. It is meant to differ from the Helpers chip, which counts every active offer.
- The lists follow, as today.
- These numbers are starting points, tuned on the emulator. The 300 dp map rule wins.

### 6.3 Supplies (rebuilt)

- The heading "What's short?" stays, with the Pledge and Receive buttons under it.
- A green tab switch replaces the segment pill: Short / Centres / Pledges, each with its count.

**Short view**
- A summary card comes first:
  - a ring of about 120 dp with the covered share in the middle, for example "62%" over "covered";
  - beside it, "{n} items short" (the same count as the Short tab: one per item per centre) and "{n} centres" (centres with at least one shortage).
- The covered share is the sum, over every needed item at every centre, of min(on hand + on the way, needed), divided by the sum of needed. "On the way" counts open pledges, as `CoverBar` does.
- When nothing is needed anywhere, the whole card is hidden. When something is needed but nothing is short, the card (at 100%) sits above "Nothing short".
- Then come "Suggested moves" and "Short now", as today, with the existing cover bars.

**Centres view**
- On each centre card, a 56 dp ring of that centre's covered share replaces the icon tile. A centre that needs nothing keeps its icon tile.
- The rest of the card stays as it is.

**Pledges view:** theme only.

### 6.4 Me (rebuilt)

- **Top:** the "Me" headline goes. A large initial circle in pale green, the name, the phone number and a pencil. The whole header opens the edit dialog, as today.
- **Three stat chips** in a row, each an icon, a number and a label. Me is not tied to one crisis, so they count across all of them:
  - "Posted": requests I created, including calls I logged for others;
  - "Helped": requests I took that are now done;
  - "Changes": the phone's change log count, read with a `FutureBuilder`. It moves out of the version line, which becomes "Sanad 1.0 · works offline".
- **Under the chips:**
  - the green "I'm safe" button;
  - "My offer", when there is one.
- **Settings** as outlined rows:
  - Language (today's EN button);
  - Low power (switch);
  - Limits (arrow).
- The AI card and the Demo card stay, in the new card style.
- The version line stays at the bottom.

### 6.5 New pieces in the kit

| Piece | What it is |
|---|---|
| `OutlineRow` | A settings row with an icon, a label and a trailing widget or arrow |
| `StatChip` | An icon, a big number and a small label |
| `PastelTile` | A big number, a label and a background colour; can be tapped |
| `CoverRing` | A ring with a percent in the middle; the share is clamped to 0–1 and rounded |
| `ViewSwitch<T>` | The green tab switch |
| `MiniNeedCard` | The sideways card; it takes the distance text and `now`, so it needs no store |

`StatTile` and `StatGrid` have no callers; they are deleted, and `StatChip` and `PastelTile` replace them.

Pure helpers:
- **Ledger cover:**
  - `Ledger.coverAll()` returns `double?`, null when nothing is needed;
  - `Ledger.coverOf(Centre)` returns `double?`, null when that centre needs nothing.
- The ring rounds down, so 99.6% shows "99%", never "100%" next to "1 items short". The arc is coloured by level, using the same thresholds as `Gap.level`: under 50% short, under 100% low, 100% ok. In Arabic the sweep mirrors.
- **`stripNeeds`:** builds the card row (mine first, then urgent, filtered, at most 5).
- **`freeHelpers`:** counts active offers whose helper is on no request now.
- **`myCounts`:** returns how many requests I posted and how many I helped. The change count stays async in the store.

### 6.6 New words (English, Malay, Arabic)

'open requests', 'helpers free', 'covered', '{n} items short', '{n} centres', 'Posted', 'Helped', 'Changes', 'Sanad 1.0 · works offline'.

The old version-line row goes. The file's existing TODO verify note covers the new Malay and Arabic rows.

Any label that is dropped also loses its row, because the l10n test checks that every row is used.

## 7. Risks

- **Inter is wider than Quicksand.** Malay tab labels may not fit, so check the bar in all three languages.
- **The card row and the lower sheet leave less room for the map.** The 300 dp rule guards this.
- **Large text (1.3×).** Stat chips, tiles and the mini cards must wrap or shrink, never overflow.
- **Right to left.** In Arabic, the card row must start on the right and the rings must read correctly.

## 8. Left to the builder

These are the builder's call:
- exact paddings;
- ring stroke width;
- icon choices;
- animation timing (use `K.fast` and `K.medium`);
- the sheet's start height, within the 300 dp rule.


## Template pass, Rescue Red (2026-12-18, later the same day)

The user found the first pass too plain and asked to move the content into the two template shots (Nixtio's "Local Social Network App" and Outcrowd's "Social Activity Mobile App") with ResQCall's Rescue Red for emphasis. This overrides the colours above.

- **Emphasis:** Rescue Red `#C9382F` (white text 5.1:1), text red `#B3261E` (6.5:1 on white), soft red `#FDECEA`. It marks each screen's main button, the chosen tab and view switch, links and the logo.
- **Green stays for "good":** free helpers, verified updates, done, a set place, a saved key.
- **Page:** a soft lavender wash (`#ECE8FB` to `#F6F6FA`) behind the tabs, flat in low power. Greys are neutral, not green-tinted. White panels (radius 28) group blocks.
- **Top of each tab:** the crisis in a white pill on the start side and a round wifi button on the end, as in the template's location pill and bell. The logo row is gone from the tabs; Welcome keeps it.
- **Tiles:** yellow `#F7DE8A` and lilac `#DCD3FB`, an icon in a white circle on top and a big light number (40, weight 400).
- **List buttons:** "I'll go" is dark (`#17181D`), so a long list doesn't turn red.
- **Supplies:** the view switch sits under the heading; a 210 dp ring with an icon over the percent; then "By centre", a bar per centre with its percent, as in the template's list under the ring.
- **Updates:** each card is tinted by its kind (road, evacuate, shelter, water, aid, warning, notice), as in the template's inbox rows; an unverified one stays white with a red edge.
- **Me:** the profile and its three counts sit in one white panel; settings rows are white with no edge.
- **SOS page:** neutral dark greys. ResQCall's own screens (call choices, calling rings) are features for later.
- **App icon:** the same white mark, now on Rescue Red (the adaptive background colour and the round PNGs for older phones).
