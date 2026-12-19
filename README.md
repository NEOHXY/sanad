# Sanad (سند)

Neighbours helping neighbours in a crisis. An Android app that works with no signal.

Built for Conf Muslim Hack 2026, track "Community-Led Crisis Response".

*Sanad* means support, something to lean on. In hadith study, the *sanad* is the chain of narrators that shows a report is true. Sanad's updates carry a chain like that: each one is signed, and any phone can check who signed it.

## What it does

Every feature and every user flow, step by step, is in [FEATURES.md](FEATURES.md).

- **Help board.** Post a need: what kind, how many people, who is at extra risk, and where. Helpers say what they can do (boat, 4x4, medic, cook...). The most urgent needs come first, and each need lists the nearest helpers with the right skills. A helper taps "I'll go". The exact place and phone number show only to that helper. Requests and helpers pass from phone to phone by QR code (**Scan** and **Share by QR** on Help).
- **Take a call.** For a volunteer on the phone with someone in trouble. Sanad reads the call notes, checks for danger signs first (any sign means "Call 999 now"), then asks the right questions for the need and turns the answers into a request on the board. It never makes a medical call: a person ticks every sign.
- **Verified updates.** The crisis admin gives coordinators a key. A coordinator signs an update ("Bridge closed"), and it passes from phone to phone by QR code. Each phone checks the signature itself (Ed25519), with no internet. A changed or unsigned update shows "Unverified. Do not forward.".
- **Supplies.** Relief centres count their stock. Sanad shows what is short and suggests moving spare stock from one centre to another. Donors pledge supplies and get a receipt code; the centre scans it when the goods arrive. Every stock change is kept.
- **I'm safe and SOS.** One tap writes an SMS with your place on a map link. SOS has a big 999 button and Ambulance, Fire and Rescue, and Police cards (all dial 999), with a 3-second countdown you can cancel. It shows your place as a Plus Code to read to the call taker, your medical info for a helper, and first aid tips.
- **On the way.** A helper says about how long they will take; the request shows "about 20 min", and the helper can text the person. Every request, offer and call has a reference code (SND-...) in your History.
- **Safety tips.** Short steps for flood, fire and first aid, built in so they work with no signal, each linked to its source.
- **Any crisis.** Floods, landslides, fires, power cuts, missing people, or a neighbour who needs help. The need list follows the crisis type.
- **English, Malay and Arabic.** Arabic reads right to left.
- **Gemini, if you want it.** Off by default. With a key, it reads a typed request ("my mother is 80, water at knee level") into the form, reads a volunteer's call notes, and sums up the verified updates. Without it, the phone reads typed requests with its own word lists.

## Works with no signal

- Everything is kept on the phone. There are no accounts and no server.
- Updates, crisis keys, centres, pledges, requests and helpers move between phones by QR code. A long list splits into several codes.
- Checking a signature needs no internet.
- The map needs signal the first time you look at an area. Sanad keeps the tiles it has shown for 7 days.

## Try it

You need Android 7.0 or newer. The APK is 71 MB.

1. Get `app-release.apk`. (There's no download link yet. Build it as shown below.)
2. Open it on the phone. Android asks you to allow installs from that app; allow it once.
3. Open Sanad, pick "I need help" or "I can help", and type a name.
4. On the Help tab, tap **Load demo**. It loads a made-up flood and a house fire in Melaka.

Then, for example:

- **Help:** tap a red pin, then "I'll go".
- **Updates:** a signed update shows "Verified · Ketua Kampung Sungai Rimbun". A fake one shows "Unverified. Do not forward.". Tap either to see who signed it.
- **Supplies:** under "Suggested moves", tap Send. The transfer gets a receipt code for the other centre to scan.
- **Me:** "I'm safe", the language, and Limits.

## Build it

Uses Flutter 3.47 (Dart 3.13).

```
cd app
flutter pub get
flutter test
flutter build apk --release
```

The APK lands in `app/build/app/outputs/flutter-apk/app-release.apk`. It is signed with Flutter's debug key: fine to share for a hackathon, not for the Play Store.

**Gemini key.** Either paste it on the Me tab (it stays on that phone), or copy `app/secrets.example.json` to `app/secrets.json`, add the key, and build with `--dart-define-from-file=secrets.json`. `secrets.json` is ignored by git. Don't share an APK built with a key: anyone can pull the key out of it.

## Honest limits

- Sanad does not replace 999 or Bomba.
- Requests, helpers and updates pass one phone at a time, by QR code. There is no mesh or cloud sync, so a phone only knows what it has scanned.
- Two helpers on different phones can take the same request before their phones swap codes. When they do swap, the copy with more steps wins, and on a tie the first to take it. A board code holds names, phone numbers and places, so show it only to people who are helping.
- "Verified" means a key the crisis admin trusts signed it. Trust depends on who holds the keys. A coordinator key on a lost phone can sign until it expires (1 to 30 days, set by the admin).
- GPS can be wrong. The map needs signal to load new areas.
- Gemini is optional, needs signal, and can be wrong. When it's on, typed requests and verified updates go to Google.
- The SMS buttons open your SMS app with the text filled in; you choose who gets it. Whether 999 takes SMS in Malaysia is not checked (TODO verify).
- The Malay and Arabic have not been checked by native speakers (TODO verify).
- Tested on the Android emulator only (Medium_Phone, Android 17), not on real phones, and not with real users or in a real crisis.
- Android only. The iPhone build has not been made.
- The map tiles come from OpenStreetMap France's free server, which is meant for light, not-for-profit use. Heavy use would need our own tile server.
- The demo crisis, people and places are made up.

## Privacy

What leaves the phone:

- map tile requests to OpenStreetMap France, which show the area you are looking at, and a check that its server can be reached;
- Gemini requests, only if you turn Gemini on and add a key;
- the SMS you choose to send, and the QR codes you choose to show.

Your name, and your phone number if you add one, are shown only to the people you help or who help you. A Help board QR code carries the exact places and phone numbers on it (the other phone shows them by the same rules), so show it only to people who are helping. Medical info stays on your phone: it shows on your SOS page and is never put in a QR code.

## Credits

- App icon and in-app icons: [Material Icons](https://fonts.google.com/icons) by Google, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The app icon is the "volunteer_activism" (rounded) icon in white on Rescue Red.
- Map: [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, Humanitarian (HOT) style hosted by OpenStreetMap France.
- Font: [Inter](https://github.com/rsms/inter) by The Inter Project Authors, SIL Open Font License 1.1 (`app/assets/fonts/LICENSE.txt`).
- Look: based on Dribbble shots listed in [docs/ui-references.md](docs/ui-references.md).

## Licence

Not chosen yet.
