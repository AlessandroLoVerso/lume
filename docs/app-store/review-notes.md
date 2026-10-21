# Notes for App Review

Paste the section **"Notes" (text for App Store Connect)** into App Store Connect → your version →
*App Review Information* → *Notes*. The rest of this file is background for you.

Sign-in information: select **"Sign-in required" = off**. Lume has no account of its own; basic
filtering can be tested on YouTube and Reddit without signing in to anything.

Contact information (required by App Store Connect): your name, phone and email — fill in yourself.

---

## Notes (text for App Store Connect)

Apple limit: **4000 bytes**. This block: 3363 bytes.

```text
WHAT LUME IS
A focused browser for the user's own social accounts. It opens the mobile websites of Instagram, YouTube, X, Reddit, Facebook and Snapchat (experimental) in WKWebView and hides endless-consumption parts: short-video feeds, recommended/"For you" feeds, Explore, suggested and sponsored posts. Messages, profiles, search and posting stay. UI language: Italian. Not affiliated with Meta, Google, X, Reddit or Snap; no logos used.

HOW FILTERING WORKS
Injected CSS + WKUserScript hide elements and stop navigation to short-video feeds (a YouTube /shorts/ID link opens as /watch?v=ID). No automation, no scraping, no storing of page content, no login on the user's behalf; Lume never sees passwords (typed on the website, as in Safari). Cookies live per account in separate WKWebsiteDataStores on device; deleting an account deletes them. Other domains open in Safari. Reporting/blocking of user content stays available on each website.

WHY FAMILY CONTROLS
Only so users can shield the original social apps on their own device and be sent to the filtered version. AuthorizationCenter.requestAuthorization(for: .individual); FamilyActivityPicker (opaque tokens, Lume never knows which apps); ShieldConfiguration = custom block screen; ShieldAction = posts a local notification that opens the network in Lume (shield extensions can't open apps); DeviceActivityMonitor = "Post Mode" lifts the shield for 10 minutes to post from the real app, then restores it even if Lume is closed. No parental use, no data leaves the device. Revocable in Settings > Screen Time.

PRIVACY
No Lume account, server, analytics, ads or third-party SDKs. Stats, routines, preferences stay on device. Local notifications only. Data Not Collected.

OPEN SOURCE (GPL-3.0): https://github.com/AlessandroLoVerso/lume

TEST WITHOUT LOGIN
1. Launch, complete the short onboarding (Screen Time can be skipped).
2. Home tab: open YouTube from the grid. No Shorts shelf; search and play any video.
3. "Incolla un link" (Paste a link; on Home or in the large widget): paste a youtube.com/shorts/ URL. It opens as a normal video; swiping to the next short is not possible.
4. Open Reddit: Popular and r/all are hidden.
5. Swipe up from the bottom edge or use the top pill menu to return to Home. "Benessere" (Wellbeing) tab shows on-device time, hidden items and routines.
6. Instagram, X, Facebook need the reviewer's own account; optional.
7. Snapchat is "experimental": its website targets desktop and may refuse phones; Lume then shows a message.

SCREEN TIME (physical iPhone, iOS 17+; does not work in Simulator)
1. "Blocco" (Block) tab > "Blocca le app originali" > approve the system prompt.
2. "Scegli le app da bloccare" > pick any installed app; optionally link it to a network ("Collega le tue app").
3. Allow notifications.
4. Open that app: Lume's amber block screen appears. Tap "Vai su Lume" (Go to Lume), then the notification: the network opens in Lume. "Incolla un link" (Paste a link) on the same screen opens the link sheet the same way.
5. Blocco > "Sblocca per 10 minuti": the app opens, a countdown Live Activity starts, the shield returns after 10 min ("Riblocca adesso" re-locks now).

OTHER
Background audio keeps a web video's sound playing when the screen locks ("Tu" (You) tab > YouTube to turn off). Camera/mic/photos strings: uploading media to websites via WebKit's file input.
```

---

## Background (not to paste)

### Points App Review may raise, and the answer already in the note

| Risk | Guideline | Where the note answers it |
|---|---|---|
| "Repackaged website" | 4.2 / 4.2.2 | Filtering engine, Screen Time shields, Post Mode, routines, stats, widget, Live Activity: native features beyond the websites. |
| Use of third-party services | 5.2.2 ("ensure that you are specifically permitted to do so under the service's terms of use. Authorization must be provided upon request.") | Partly: Lume is a user-agent for the user's own accounts with no automation. **Not solvable by text alone**: if Apple asks for authorization from Meta/Google/X/Reddit/Snap you won't have it. This is the main approval risk; similar "filtered social" apps exist on the Store, but I could not verify how Apple handled them. |
| YouTube background audio | 5.2.3 ("Streaming of audio/video content may also violate Terms of Use") | Mentioned honestly. If rejected for this, the fastest fix is turning background audio off by default or removing it. |
| Trademarks | 5.2.1 | Own icons, non-affiliation line in description and app. Do not use social logos in screenshots' frames or the icon. |
| User-generated content | 1.2 | Reporting/blocking stays on the websites. |
| Social sign-in | 5.1.1(v) | Credentials and tokens never leave the device; deleting an account removes its cookies. |
| Family Controls misuse | 2.5.1 (APIs for their intended purpose, mentioned in description) | Screen Time is described in the App Store description and in the note. |

### Before submitting, confirm in the app
- The test steps above match the final UI labels (written from the source on 2026-10-21; tabs are
  "Home · Benessere · Blocco · Tu"). Check in particular where "Incolla un link" sits on the rebuilt Home.
- An in-app link to the privacy policy exists (guideline 5.1.1(i)); not present in the source on 2026-10-21.
- Replace `https://github.com/AlessandroLoVerso/lume`.

## Sources
- [App Review Guidelines (1.2, 2.5.1, 2.5.4, 4.2, 5.1.1, 5.2.1–5.2.3)](https://developer.apple.com/app-store/review/guidelines/)
- [Requesting the Family Controls entitlement](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement)
- [AuthorizationCenter.requestAuthorization(for:)](https://developer.apple.com/documentation/familycontrols/authorizationcenter/requestauthorization(for:))
- [App privacy details on the App Store](https://developer.apple.com/app-store/app-privacy-details/)
