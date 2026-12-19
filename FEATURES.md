# Sanad: features and user flows

This file lists what Sanad does and how each kind of person uses it, step by step. It was written from the app's code on 2026-12-18, so it describes the app as built, not as planned. PLAN.md has the original plan; the last section here lists what was planned but not built.

Sanad is an offline-first crisis-help app for Android. Neighbours ask for help, volunteers take requests, relief centres track supplies, and coordinators post signed updates that pass from phone to phone by QR code, with no signal needed.

---

## 1. At a glance

| Place | What it is for | Used most by |
|---|---|---|
| **Help** tab | A map and a list of requests for help and of free helpers; **Take a call** for requests that come in by phone | People in need, volunteers |
| **Supplies** tab | What relief centres hold, what is short, and pledges of goods | Donors, centre volunteers |
| **Updates** tab | Official updates, checked on the phone; scan and share by QR | Everyone, coordinators |
| **Me** tab | Your profile, "I'm safe", language, low power, Gemini, Limits, demo | Everyone |
| **SOS** button (red, beside the tabs) | Call 999, or text your location | Anyone in danger |

At the top of each tab:
- **Crisis chip:** the crisis you are looking at, such as "Sungai Rimbun flood, Flood, Day 1". Tap it to switch crises or start a new one.
- **Connection pill:** "Online" or "Offline" with a wifi icon, plus "{n} to share" when this phone holds updates others may not have. On the Help map, the pill becomes a round wifi button.

---

## 2. The ideas underneath

- **No account, no server.** Everything is stored on the phone. The app works in airplane mode.
- **A crisis is an "event".** Each one has a type, a name, an area and a start time. Needs, offers, centres, pledges and updates all belong to one crisis. A phone can hold several crises and switch between them.
- **Twelve crisis types in three groups:**
  - Natural disaster: Flood, Landslide, Storm, Haze, Earthquake, Tsunami.
  - Local emergency: Fire, Power or water cut, Building damage, Missing person, Other.
  - Everyday help: Neighbour help.
- **QR codes carry data between phones.** One code (or a series of codes) can hold crises with their keys, updates, a coordinator key being handed over, relief centres and pledges, and the Help board's requests and helpers. A code is "SANAD1:" plus compressed, encoded text, and each code in a series also works on its own.
- **Trust works like a sanad,** a chain of narrators. The person who starts a crisis holds its crisis key. That key certifies coordinators, coordinators sign updates, and every phone checks the whole chain itself, with no internet.
- **The map works offline for places already seen.** Map tiles are saved as they are viewed. New areas need signal.

---

## 3. Features

### 3.1 First start
- **Welcome:** pick a role ("I need help" or "I can help"), then a name and an optional phone number. The role only decides what the Help tab shows first, and it can be changed later.
- **Language** can be picked on the welcome screen: English, Malay or Arabic.
- **Location:** Android asks for it once, on the first start. If you say no, Sanad asks again only when you open something that needs a place, such as a form's "Where?" step, SOS or "I'm safe".
- **No crisis yet:** start a new one, scan a Sanad code to get one, or load the demo.

### 3.2 Crises
- **Pick a crisis** from the list on the crisis chip.
- **New crisis:** choose what happened (the 12 types), a name, an area and the centre of the area on the map, then tap **Start**. The phone that starts a crisis holds its crisis key, and so becomes its **event admin**.
- **Crisis type changes the forms:** the needs most likely for that type come first. For example:
  - Flood or tsunami: Rescue, Water, Food, Shelter.
  - Fire: Rescue, Medical, Shelter, Food.
  - Missing person: Search, Transport.

### 3.3 Help Board

**The Help tab**
- A full-screen map with a sheet you drag up from the bottom.
- **Pins:** each request is a coloured pin with its kind of need as the icon. The most urgent open request shows a label, for example "Medical · 1 person, Needs insulin". Free helpers show as green outlined pins.
- **Filters above the map:** All, Critical, Urgent (each with a count), and Helpers.
- **Map buttons:** "Go to my place" and "Show all".
- **Card row:** up to 5 request cards slide sideways just above the sheet: your own requests first, then the most urgent open ones that pass the filter. Each shows the kind of need, its status (icon and word), the note, distance and people. Tap one to open it. The row fades out when you pull the sheet up.
- **The sheet, for someone who can help:** "Who needs help?" with the open count, a big **Offer help** button, and **I need help** and **Take a call** links.
- **Count tiles** (pull the sheet up): "{n} open requests" (tap: All) and "{n} helpers free" (helpers on no request now; tap: Helpers).
- **The sheet, for someone who needs help:** "What do you need?", a red **Post a need** button and quick buttons for the six likeliest needs.
- **Scan** and **Share by QR** (under the count tiles): pass the board to another phone with no signal. Sharing shows "{n} requests · {n} helpers" as a QR code, or a series of codes, with the warning "Has names, phone numbers and places. Show it only to people who are helping." It holds the open and active requests, the helpers still free, and anything closed or stopped in the last day.
- **Scanning a board code** adds requests and helpers this phone doesn't have, and says "{n} requests" and "{n} helpers". A request already here is replaced only by a copy with more steps (claimed, on the way, done); on a tie, the one changed first wins, so the first helper to tap "I'll go" keeps it. Both phones pick the same copy.
- **The list:** "Yours" (your requests and the ones you took), "Fits what you can do" (when you have an offer), then "Most urgent first". Closed requests are hidden behind "Show closed". With no requests yet: "Post one, or scan a code from another phone."
- **The Helpers filter** shows free helpers, nearest first, each marked "Free" or "Busy · {n}".
- **A request card** shows the kind of need and number of people, the note (up to 3 lines), risk flags, distance, time, and status. Open ones posted by someone else have an **I'll go** button.

**Post a need (5 short steps)**
1. **What do you need?** Rescue, Medical, Search, Water, Food, Shelter, Power, Transport, Care, Clean-up or Other.
2. **How many people?** A counter, from 1 to 99.
3. **Anyone at extra risk?** Elderly, Disabled, Pregnant, Child, Medical condition, or "No one, next".
4. **Where?** Your GPS place, or move a pin on the map.
5. **Anything else?** A short note (up to 200 characters) and an optional phone number. The phone is shown only to the helper who takes the request.

Then:
- **"Same request?"** If an open request of the same kind was posted within about 50 m in the last 2 hours, Sanad asks before posting: "Yes, open it" or "No, post mine".
- **Posted:** "Posted. Helpers nearby can see it."

**Say it in words**
- Type the request in your own words, in English, Malay or Arabic, for example "my mother is 80, can't walk, water at knee level".
- **Read it** runs the phone's own word lists first, with no signal needed. It finds the kind of need, the number of people (adding "2 adults and 3 kids" to 5; ages such as "80" are never counted as people), and risk flags.
- If Gemini is on, Gemini reads the text next. Its answer is used when it finds a kind of need; if it fails, the phone's answer stays.
- A step log shows who read it ("On this phone" or "Gemini") and what each found.
- **Use this** fills the form, and you check each step before posting.

**How urgent a request is**

All of this runs on the phone. The weights are a first design guess, not research figures (TODO: tune them with relief groups).

| Part | Points |
|---|---|
| Kind of need | Rescue 50, Search 45, Medical 40, Water 25, Shelter 25, Food 20, Power 20, Transport 15, Care 15, Clean-up 10, Other 10 |
| Each risk flag | Elderly 10, Disabled 10, Pregnant 10, Medical condition 10, Child 8 |
| People | +1 for each person after the first, up to +5 |
| Time waiting | +1 every 15 minutes while still open, up to +10 |

- **Levels:** 60 or more is **Critical**, 30 to 59 is **Urgent**, and below 30 is **Normal**. A request with a danger sign (from Take a call) is always Critical.
- **Sort order:** open requests first, then the ones being handled, then closed ones. Within each group, most urgent first, then nearest.

**Offer help**
- **What can you do?** Boat, 4x4, Lorry, Medic, Cook, Strong hands, Shelter space, Generator, Car (pick any).
- **How far can you go?** 1 to 20 km.
- **For how long?** 2, 6, 12 or 24 hours.
- **Where are you?**, a note (for example "boat fits 6, have life jackets"), and an optional phone number.
- After posting, Sanad says how many open requests fit: "Thank you. {n} needs fit what you can do."
- A new offer replaces your old one. The Help sheet then shows "You are helping until {time}", with **Edit**.

**Matching**
- **Which skills fit which need:**

| Need | Skills that fit |
|---|---|
| Rescue | Boat, 4x4 |
| Search | Strong hands, Car, 4x4, Boat |
| Medical | Medic |
| Water | Lorry, 4x4, Boat, Car |
| Food | Cook, Lorry, 4x4, Car |
| Shelter | Shelter space |
| Power | Generator |
| Transport | Car, 4x4, Lorry, Boat |
| Care | Strong hands, Cook, Medic, Car |
| Clean-up | Strong hands, Lorry |
| Other | Anyone |

- **Best helpers for a request:** they must be free now, in the same crisis, not the poster, have a skill that fits, and be within their own travel distance. Closer and less busy helpers come first, and the top 3 show on the request's page.
- **Requests for a helper:** the open ones they can do, within their distance, most urgent first.

**Taking a request**
- **I'll go** (on a card, the pin card or the request's page) takes it at once. The toast "You took this. Go safely." has **Undo** for 6 seconds, which gives the request back.
- **The request's page** shows:
  - the kind of need and the note as the headline, then the people and risk flags;
  - who posted it and when;
  - a status bar (Open, Claimed, On the way, Done);
  - the place: "Exact place" for the poster and the helper, "Within 200 m" for everyone else;
  - **Call** and **SMS** buttons for the helper, when the poster gave a phone;
  - the best helpers, and a history of every change with who made it and when, with the request's reference code (such as "SND-FRWVQK") beside it.
- **The helper's buttons:** **On the way**, then **Mark done**. **I can't go** gives the request back ("Released. Others can take it.").
- **About how long?** Tapping **On the way** asks for a rough time: 10, 20, 30 or 60 min, or Not sure. While the helper is on the way, the request shows "On the way · about 20 min · with Nadia" and counts down; once the time has passed it says "Should be there now". The same "about 20 min" shows on the card in the list. Any other move clears the time.
- **Text them:** if the request has a phone, the helper gets a **Text them** button that opens the SMS app with "I'm on my way. About 20 min.", the reference code and their name. There is no live tracking: the time is the helper's own guess.
- **The poster's buttons:** **I got help** closes it. **Cancel request** asks first.
- **Status only moves forward:** Open, Claimed, On the way, Done, or Cancelled. The one way back is a helper giving a request back to Open.

**Privacy on the board**
- Everyone except the poster and the helper sees a place rounded to about 200 m, so a home address is not shown.
- A phone number is shown only to the helper who takes the request.
- A board QR code holds the exact place and phone number, so a helper on another phone can see them once they take the request. The other phone follows the same rules, but the code itself is not secret: show it only to people who are helping.

**Take a call (a volunteer on the phone)**

For a volunteer who answers the phone for someone in trouble, such as at a mosque desk, a relief centre or a helpline. On the Help sheet, tap **Take a call**. It has four steps, shown across the top: Safety, Need, Questions, Plan.

1. **Safety: "First, rule out an emergency."**
   - Type what the caller says as you listen, then tap **Read it**. The phone reads the notes first, in English, Malay or Arabic, with no signal needed. Gemini reads them next if it is on. Signs it finds are ticked and marked "From the notes".
   - Check the danger signs, 18 in five groups:
     - Breathing & heart;
     - Awake & alert;
     - Bleeding & injury;
     - Danger around them (rising water, fast water, fire, collapse, live wires);
     - Other signs (fast swelling, birth, suicide attempt).
   - **Any sign:** a red **Call 999 now** card lists the signs, and a red **Call 999** button stays on every step. It opens the phone's dialer with 999; the volunteer makes the call.
   - **No sign:** tap **No danger sign**.
   - The screen always says "Sanad is not a medical tool. If unsure, call 999."
2. **Need:** the kind of need, how many people, and anyone at extra risk. Sanad fills these in from the notes when it can.
3. **Questions:** two to four questions for that kind of need, ending with the exact place.
   - For example, Rescue asks "Is the water still rising?", "Can they get higher, like upstairs or the roof?" and "How deep is the water?".
   - Some answers are danger signs. "Is the water still rising? Yes" or "Are they awake and talking? No" brings up Call 999.
   - Some answers add a risk flag. "Do they use a wheelchair? Yes" adds Disabled.
   - A sign already found in the notes answers its question, so it is not asked twice.
4. **Plan:**
   - **What to do:** Call 999 now, then post. With no danger sign, "Post it to the Help board", with its urgency level.
   - **Tell the caller:** one safety line for the kind of need (Rescue: "Go to the highest safe place and stay there."), then "Keep your phone on." and "If it gets worse, call 999." TODO verify the wording with APM or Bomba.
   - **Note for helpers:** made from the notes and the answers, as in "Water rising: yes. Water depth: chest." You can change it (up to 200 characters).
   - **Where are they?** Pin their place on the map. The caller is not where you are, so it does not use your GPS.
   - **Their phone (optional).**
   - **Send by SMS** opens the SMS app with the note, a map link and their phone, to pass on to a rescuer. You pick who gets it and send it yourself.
   - **Post** puts it on the board under your name. Its danger signs go with it: it is always Critical, and the signs show in red on its card and page.

- **Where the signs come from:** the body signs follow the NHS 111 "Call 999 now" list. The "Danger around them" signs are our own choice for floods, fires and collapse. TODO verify the list with a Malaysian medic and with Bomba or APM.
- **Who decides:** the phone and Gemini only suggest. The volunteer ticks or unticks every sign. A reader can add a danger sign but never remove one.
- **Privacy:** the call notes are not saved. Only the note you post is kept.

### 3.4 Supply Ledger

**The Supplies tab** has three views and two buttons: **Pledge** and **Receive**.
- The three views switch with a tab bar under the heading.
- **Short ("What's short?"):**
  - **Cover ring:** how much of everything needed is there or on the way, for example "76% covered", with "{n} items short at {n} centres". It rounds down, so a centre that is still short never shows 100%. Hidden when nothing is needed.
  - **By centre:** one bar per centre with its percent, lowest first, coloured by level. Tap one to open the centre.
  - **Suggested moves:** spare stock at one centre, sent to a centre that is short. Nearest giver first, and each move has a **Send** button.
  - **Short now:** each item a centre is short of.
- **Centres:** every relief centre, nearest first, each with its own cover ring and marked "All good" or "{n} short", plus **Add a centre**.
- **Pledges:** every pledge and transfer, open ones first.

**Items and levels**
- **Items** (each with its unit): Water, Rice, Instant food, Baby formula, Diapers, Sanitary pads, Blankets, Sleeping mats, Medicine kits, Clothes, Hygiene kits.
- **Levels for each item at each centre** count what is on hand plus what is on the way, against what is needed:
  - **Spare:** more on hand than needed.
  - **Enough:** nothing short.
  - **Low:** short, but at least half covered.
  - **Short:** less than half covered.

**A relief centre's page**
- The centre's name, who runs it (School, Mosque, Community hall, Aid group, Welfare office, Other), where it is, and who to ask.
- **Stock:** each item as "{have} of {need}" with its level. Tap an item to set a new count, record goods given out, or change how much is needed. **+ Item** adds an item.
- **On the way:** pledges and transfers coming in.
- **History:** every change to stock (Counted, Received, Sent out, Given out, Came back), so counts can be checked.
- Stock is never a single number that gets overwritten. It is the sum of every change, so nothing is lost.
- **New centre:** name, who runs it, where, and who to ask (optional).

**Pledge supplies (for donors)**
1. **To:** pick a centre. Each shows "All good" or "{n} short".
2. **What:** set an amount for each item.
3. **Too much check:** if a pledge would give a centre more than it needs, Sanad says so ("Not needed here now", "Only {n} more needed here") and names the centre most short of it ("{place} is short of {n}"). Then pick **Send to {place}**, **Pledge anyway** or **Change amounts**.
4. **Receipt code:** a six-character code, such as "K7P 4QX", shown with a QR code: "Show this at the centre". The code leaves out letters that look alike (0 and O, 1, I and L).
5. **On my way** marks it as on the way. **Cancel** asks first.

**Receive a delivery (for centre volunteers)**
1. **Receive**, then scan the code on the giver's phone (camera or photo) or type it, then **Check code**.
2. "Code matches", then **What arrived?** (the amount of each item), then **Received**.
3. The stock goes up, as in "Added to {place}".
- **Clear errors** for a wrong code:
  - "No open pledge with this code"
  - "This code is for another pledge"
  - "Already received"

**Transfers between centres**
- **Send** on a suggested move makes a transfer from one centre to another, with its own receipt code. It starts as "On the way".
- Stock leaves the giving centre when it is sent ("Sent out") and arrives when it is received. A cancelled transfer goes back into the giving centre's stock ("Came back").
- **Pledge status:** Pledged, On the way, Received, or Cancelled. It only moves forward.

### 3.5 Verified Bulletins

**The Updates tab**
- **Scan** and **Share all** at the top.
- Each update shows a trust line first, then its title, details, area, time, and "expires in…".
  - **"Verified by {name}"** in green when the chain checks out.
  - **"Unverified. Do not forward."** in red when it does not.
- **Share by QR** on each update.
- Expired updates grey out ("expired 1 h ago").
- **What's happening** (only when Gemini is on): a short summary of the verified updates only, with "AI can be wrong. Read the updates below."
- **Safety tips:** three tiles, Flood, Fire and First aid, shown even with no crisis.
- **Coordinator? Use your key** at the bottom.

**Keys and roles**
- **Event admin:** the phone that started the crisis. It can sign updates itself, and can **Add coordinator**: a name, a role or group (such as "Village head"), and how long the key lasts (1, 7 or 30 days). This makes a key code, a QR to show only to that person ("Anyone who scans it can sign for this crisis.").
- **Coordinator:** scans the key code, sees "Sign for this crisis" or "Not me", and can then post signed updates. Their key shows "Valid until {date}" and can be removed ("Stop signing on this phone").
- **Demo:** "Use demo key" signs as the demo village head.

**Post an update (coordinators and the admin)**
- **New bulletin:**
  - **Kind:** Road closed, Evacuate, Shelter open, Water level, Aid, Warning or Notice.
  - **Title:** up to 60 characters.
  - **Details:** up to 200.
  - **Where:** up to 60.
  - **Expires in:** 3 h, 12 h, 1 day or 3 days.
- **Sign and post** signs it with Ed25519, then says "Signed and posted. Share it by QR."

**Check an update ("Who signed this?")**
- **Tap the trust line** to see the chain: "Signed by {name}", "Certified by the event admin", and the crisis key as a short code ("4F2A 9C1B 7D3E") to compare with the one the organiser posted.
- It says "Checked on this phone. No internet needed."
- **Reasons an update fails:**
  - this phone has no key for the crisis;
  - the coordinator isn't certified for it;
  - their certificate expired;
  - the text was changed, or the signature is wrong.

**Share and receive by QR**
- **Share:** a QR code, or a numbered series ("1 / 3") when there is a lot to send: "Keep scanning until all {n} are in." It works with no signal.
- **Scan:** with the camera, or **From photo** when there is no camera. The result says what arrived: "{n} new updates", "{n} unverified", "New crisis: {name}", or "Already on this phone". A code from another app shows "Not a Sanad code".

### 3.6 SOS and "I'm safe"
- **SOS** opens a dark "Get help now" page:
  - **A big 999 button** with a soft red glow.
  - **Pick who you need:** Ambulance, Fire and Rescue, Police. Every one dials 999 (Malaysia's one number for all three; TODO verify), and the calling screen says "Ask for: Ambulance". "Only for real emergencies."
  - **Calling screen:** rings round a red circle and "Calling 999 in 3". **Cancel** (or Back) stops it; **Call now** skips the wait. At zero it opens the phone's dialer with 999 and notes the call for History. The rings stand still when the phone asks for less motion, or in low power.
  - **You are here:** the place as a Plus Code in big letters, such as "8FVC 9G8F+6X", with "Read this code to the call taker.", the nearest relief centre within 5 km ("Near SK Sungai Rimbun hall · 350 m") and the coordinates. With location off: "Location is off" and **Try again**.
  - **SMS my location** opens the phone's SMS app with "I need help. I am not safe.", your coordinates, a map link and your name filled in.
  - **Medical info:** your name, blood type, allergies, and conditions and medicines, for whoever is helping you, with **Call {contact}** for your emergency contact. If none is filled in, an **Add medical info** link shows instead.
  - **First aid** opens the safety tips at First aid.
  - It always shows "Sanad does not replace 999 or Bomba."
- **I'm safe** (on Me) opens the SMS app with "I am safe." and your place.
- In both cases, you pick who gets the message and send it yourself. Sanad never sends by itself.

### 3.6a Safety tips
- Flood, Fire and First aid, picked with a pill switch at the top. They are built in, so they work with no signal.
- Short numbered steps, each reworded from a linked page:
  - **Flood:** don't walk, swim or drive through flood water; move to higher ground or a higher floor; leave when told; turn off the power if it is safe to. (Ready.gov, US)
  - **Fire:** get out fast, then call 999; crawl low under the smoke; if your clothes catch fire, stop, drop and roll, covering your face. (Ready.gov, US)
  - **First aid:** burns, heavy bleeding, not breathing, and not awake but breathing. (British Red Cross, UK)
- "Reminders only. In danger, call 999."
- **Links** under each topic open the source page in the browser. Flood also links to Public Infobanjir (JPS) for river levels and MET Malaysia for weather warnings.
- Haze and landslide are left out: no source could be checked for them. The sources are from the US and the UK, because the Malaysian pages (Bomba, KKM) could not be read when the tips were written (TODO verify with them).

### 3.7 Me and settings
- **Profile:** a big initial, name and phone; tap to **Edit profile**.
- **Counts:** Posted (requests you made, calls you logged included), Helped (requests you took that are done) and Changes (the phone's change log).
- **Medical info:** blood type (or "Don't know"), allergies, conditions and medicines, and an emergency contact's name and phone. All of it is optional. "Stays on this phone. Shown on the SOS page." It is never put in a QR or sent anywhere. The row shows your blood type once it is set.
- **History:** what you asked for, the requests you took, your offers and your 999 calls, newest first. Each line shows its status and a reference code such as "SND-FRWVQK"; tap the code to copy it, or the line to open the request. A request has the same code on the asker's phone and the helper's, so both can quote it. With nothing yet: "Your requests, help and calls show here."
- **My offer:** your current offer, with **Stop**.
- **Language:** English, Malay or Arabic. Arabic switches the whole app right to left.
- **Low power:** Help shows the list only, with no map, so no map tiles are drawn or downloaded. A small "Low power: map off" line says so.
- **Limits:** an honest list of what Sanad cannot do (see section 6).
- **AI:** Gemini on or off, and your own Gemini key. The key stays on the phone, and "When on, only typed requests, call notes and verified updates go to Google."
- **Demo:** Load demo, Reload, Remove.
- **Footer:** "Sanad 1.0 · works offline". Every change is logged on the phone; the count shows in Changes above.

### 3.8 AI (Gemini, optional)
- **Off by default.** Everything works without it.
- **Three jobs only:**
  - reading a typed request ("Say it in words");
  - reading a volunteer's call notes for danger signs and the need ("Take a call");
  - summing up verified updates ("What's happening").
- **Its limits:**
  - The phone's own word lists always run first.
  - A failed or busy call falls back to them, or tries a lighter model once.
  - The answer is always checked by a person before posting.
- **The key:** a release build carries no key. You paste your own (from Google AI Studio), or a private build adds one through a file that is kept out of git.

### 3.9 Languages
- **English, Malay and Arabic** cover every screen, with Arabic right to left. The translations have not yet been checked by a native speaker (TODO verify).
- **Names in Arabic:** people's names and places keep their own reading direction inside Arabic text.
- **Demo content** (crisis names, requests, updates, centres) stays in English, by decision.

### 3.10 Demo data
- **Two made-up crises in Melaka:**
  - "Sungai Rimbun flood", the main one;
  - "Taman Seri Cempaka fire", a small one, to show that Sanad is not flood-only.
- **The demo includes:**
  - requests and helpers spread over the area;
  - relief centres with stock;
  - pledges;
  - signed updates, plus one fake update that shows "Unverified".
- All of it is clearly fictional, and it can be loaded, reloaded or removed from Me.

---

## 4. User flows, step by step

### Flow A. First start (anyone)
1. Open Sanad, pick a language if needed, then choose **I need help** or **I can help**.
2. Enter a name and, if you like, a phone number, then tap **Continue**.
3. Android asks for location once. Allow it, or say no and set places by hand later.
4. **Help tab, no crisis yet:** tap **New crisis**, scan a Sanad code someone shows you (Updates, then **Scan**), or **Load demo**.

### Flow B. Ask for help (person in need)
1. On Help, tap **Post a need** or a quick need button. (A helper taps **I need help**.)
2. Pick the need, the number of people, anyone at extra risk, and the place. Add a note and a phone number if you like.
   - Or tap **Say it in words**, type it as you would say it, tap **Read it**, check the result, then **Use this**.
3. If Sanad asks "Same request?", open the one already there or post yours.
4. **Post.** Your request appears under "Yours", and on the map rounded to about 200 m.
   - No signal? Tap **Share by QR** on Help and let a helper scan it, so your request reaches their phone.
5. **Watch its status:** when a helper takes it, the card shows "with {name}"; then On the way, with "about N min" if they gave a time; then Done.
6. Tap **I got help** to close it, or **Cancel request** if you no longer need it.

### Flow C. Help someone (volunteer)
1. On Help, tap **Offer help**. Pick what you can do, how far you can go, for how long, and where you are.
2. Sanad says how many requests fit. They show under "Fits what you can do".
   - To see requests posted on other phones, tap **Scan** on Help and scan their **Share by QR** code. Share yours back after you tap **I'll go**, so their phone shows the request is taken.
3. Pick one (from the list, or a pin on the map), then tap **I'll go**. Tapped by mistake? **Undo** within 6 seconds.
4. Open the request to see the exact place and, if given, **Call** or **SMS** the person.
5. Tap **On the way** and pick about how long you will take; **Text them** if there is a phone. Then **Mark done** when finished. If you can't make it, tap **I can't go** so others can take it.

### Flow D. Start a crisis and name coordinators (event admin)
1. Tap the crisis chip, then **New crisis**. Pick what happened, a name, the area and its centre on the map, then **Start**. This phone now holds the crisis key.
2. On Updates, tap **Event admin**, then **Add coordinator**. Enter their name, role or group, and how long the key lasts, then **Make key code**.
3. Show the key code only to that person. They scan it (Flow E).
4. Post the crisis key's short code where people can check it, such as a mosque or village notice board.

### Flow E. Post and spread a verified update (coordinator)
1. **Get a key:** scan the key code from the event admin, then tap **Sign for this crisis**.
2. On Updates, tap **New bulletin**. Pick the kind, then write a title, details and where, and choose when it expires.
3. Tap **Sign and post**.
4. Tap **Share by QR** on the update, or **Share all**, and let others scan it. A series of codes counts up ("1 / 3").

### Flow F. Get updates with no signal (resident)
1. On Updates, tap **Scan**. Point at another phone's Sanad code, or use **From photo**.
2. Sanad says what arrived, such as a new crisis or "{n} new updates".
3. Read the trust line on each update. Tap it to see who signed it and compare the crisis key's short code with the posted one.
4. An update marked **Unverified. Do not forward.** should not be shared.
5. Pass the verified ones on with **Share by QR**.

### Flow G. Pledge supplies (donor)
1. On Supplies, check **Short** to see what centres need.
2. Tap **Pledge**. Pick a centre, then set amounts.
3. If Sanad warns that the centre may have enough, send the goods where they are short (**Send to {place}**), pledge anyway, or change the amounts.
4. Keep the **receipt code** that appears. Tap **On my way** when you leave.
5. At the centre, show the code (QR or the six characters).

### Flow H. Run a relief centre (centre volunteer)
1. **Add the centre** if it is new: name, who runs it, where, and who to ask.
2. **Count the stock:** tap **+ Item** or an item's row, then set what is here now and what is needed.
3. **When goods arrive:** tap **Receive**, then scan or type the giver's code, set what arrived, then **Received**. Stock goes up.
4. **When goods go out:** record **Given out** on the item.
5. **Help other centres:** on Short, look at **Suggested moves**. Tap **Send** to move spare stock to a centre that is short. That centre receives it with the code, as in step 3.
6. **Check the history** when counts look wrong. Every change is kept.

### Flow I. Emergency
1. Tap the red **SOS** button.
2. **Call 999**, or **SMS my location** to someone who can help. The SMS app opens with your place filled in; pick who gets it and send.
3. **Ahead of time:** on Me, fill in **Medical info**, so a helper can read it on the SOS page and call your emergency contact.
4. **Once safe:** on Me, tap **I'm safe** to text family the same way.

### Flow J. Settings
- **On Me:**
  - change your **Language**;
  - turn on **Low power** to save battery;
  - read **Limits**;
  - turn **Gemini** on with your own key;
  - load, reload or remove the demo.

### Flow K. Take a call (volunteer on the phone)
1. On Help, tap **Take a call**.
2. Type what the caller says as you listen, then tap **Read it**.
3. Check the danger signs. If any is reported, tap **Call 999**, tell 999 where they are and what is happening, then go on.
4. Pick the need, the number of people and anyone at extra risk (often already filled in).
5. Ask the questions on screen and tap or type the answers.
6. On the plan: read the safety lines to the caller, check the note, and pin their place.
7. **Post** it to the Help board for a helper to take, or **Send by SMS** to pass it on.

---

## 5. How a request and a pledge move

```mermaid
stateDiagram-v2
    [*] --> Open: posted
    Open --> Claimed: I'll go
    Claimed --> Open: Undo / I can't go
    Claimed --> OnTheWay: On the way
    OnTheWay --> Open: I can't go
    Claimed --> Done: Mark done / I got help
    OnTheWay --> Done: Mark done / I got help
    Open --> Done: I got help
    Open --> Cancelled: Cancel request
    Claimed --> Cancelled: Cancel request
    OnTheWay --> Cancelled: Cancel request
```

```mermaid
stateDiagram-v2
    [*] --> Pledged: Pledge (donor)
    [*] --> OnTheWay: Send (transfer between centres)
    Pledged --> OnTheWay: On my way
    Pledged --> Received: code checked at the centre
    OnTheWay --> Received: code checked at the centre
    Pledged --> Cancelled
    OnTheWay --> Cancelled
```

```mermaid
flowchart LR
    U[Update] -- signed by --> C[Coordinator key]
    C -- certified by --> K[Crisis key, held by the event admin]
    K -. its public key is on every phone with the crisis .-> P[Any phone checks the chain offline]
```

---

## 6. Limits and what is not built

**Limits, as the app states them (Me, Limits)**
- Sanad does not replace 999 or Bomba.
- Updates, requests and helpers pass by QR code, one phone at a time. There is no mesh or cloud sync yet.
- Two helpers on different phones can take the same request before their phones swap codes. Check the request before you go.
- "Verified" means a key the crisis admin trusts signed it. Trust depends on who holds the keys.
- GPS can be wrong. The map needs signal to load new areas.
- Gemini is optional, needs signal and can be wrong.
- The demo crisis, people and places are made up.

**Planned in PLAN.md but not built**
- Phone-to-phone mesh sync (Bluetooth or Wi-Fi Direct). It was cut to the roadmap.
- Alerts to helpers about new matching requests.
- A photo on a request.
- "Check on neighbour" (a list of vulnerable people kept ahead of time).
- Trust levels for volunteers (vouched by a coordinator).
- Scam-safe donation details (bank details only from verified groups).
- An SMS gateway for people without smartphones, and an SMS form of updates.
- Saved family contacts for "I'm safe".
- Download or delete my data, and auto-deleting finished requests after 30 days.
- A web dashboard for coordinators, and voice input.

**Other open items**
- Translations need a native speaker's check.
- The release APK is signed with the debug key.
- Testing so far is on the Android emulator only.
