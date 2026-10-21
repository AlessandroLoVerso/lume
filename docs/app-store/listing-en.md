# App Store listing — English

Ready-to-paste texts for an **English (U.S.)** localization in App Store Connect. The app UI is Italian
for 1.0: add this localization when the English UI ships, or earlier if you accept that the store page
is in English while the app is in Italian (in that case say so in the description — a line is included
below, remove it once the app is translated).

Counts are computed on the exact text of each block (Unicode characters; for keywords also UTF-8
bytes, because Apple's limit is in bytes).

Apple rules applied (see Sources): name 2–30 characters, subtitle ≤ 30, promotional text ≤ 170,
description ≤ 4000, keywords ≤ 100 bytes; subtitles must not reference other apps (guideline 2.3.7);
keywords must not contain names of other apps or companies; frameworks used should be mentioned in the
description (guideline 2.5.1).

---

## App name (≤ 30)

Main proposal:
```text
Lume: Social Without Scroll
```
Characters: 27 / 30

Alternatives (names must be unique on the App Store):
```text
Lume – Social, No Loop
```
Characters: 22 / 30

```text
Lume: Less Scroll, More Time
```
Characters: 28 / 30

```text
Lume
```
Characters: 4 / 30

> Not verified: name availability can only be checked in App Store Connect when creating the record
> or the localization.

## Subtitle (≤ 30)

```text
Your socials, minus the loop
```
Characters: 28 / 30

Alternatives:
```text
No more endless video feeds
```
Characters: 27 / 30

```text
Filtered socials, your time
```
Characters: 27 / 30

## Promotional text (≤ 170)

```text
Messages, profiles and search stay; endless videos, recommended feeds and sponsored posts go. No account, no server: everything stays on your iPhone.
```
Characters: 149 / 170

## Description (≤ 4000)

```text
Lume opens the websites of your social networks in its own browser and removes the part designed to keep you scrolling. Messages, profiles, search and posting stay; endless short-video feeds, "recommended" feeds, suggested posts and sponsored posts go away.

WORKS WITH THE WEBSITES OF
• Instagram: messages, stories, profiles and search stay; swipeable short videos, Explore, suggested and sponsored posts go.
• YouTube: search, subscriptions and regular videos stay, with background audio; vertical short videos, Home recommendations (optional) and ads go.
• X: Following, messages, profiles and search stay; the algorithmic feed, trends and suggestions go.
• Reddit: your communities, posts and messages stay; Popular, r/all, recommended and promoted posts go.
• Facebook: groups, profiles and events stay; swipeable videos and sponsored posts go.
• Snapchat (experimental): web chat.

ONE VIDEO, NOT THE LOOP
If a friend sends you a video in a chat, it opens. Swipe to the next one and Lume takes you back to the conversation.

BLOCK THE ORIGINAL APPS WITH SCREEN TIME
With your permission, Lume uses Apple's Screen Time to shield the apps you pick. When you open one, a warm Lume screen appears: tap "Go to Lume" and you land in the same network, filtered. Your selection stays private: Lume can't even see which apps you chose.

POST MODE
Need to post a story or video from the real app? Unlock it for 10 minutes, with a countdown in the Dynamic Island. Then it locks again by itself.

ROUTINES AND NIGHT MODE
Pick the hours when a calm screen replaces your feeds. If you really need it, "5 more minutes" is a long press away.

WELLBEING THAT STAYS YOURS
In the Wellbeing tab: today's time per network, the last 7 days, blocked items. All computed and stored on your phone.

ALSO
• Up to 10 accounts per network, each with its own separate sign-in.
• A Home Screen widget: one tap and you are in the network, already filtered.
• Paste a link: copy a link to a post or video and it opens already filtered.
• Automatic light and dark theme, gentle notices, light haptics.

PRIVACY, FOR REAL
Lume has no account of its own, no server, no ads and no analytics. It collects no data: preferences, stats and routines stay on your iPhone. You type your passwords directly on the networks' websites, as in Safari.

OPEN SOURCE
Lume is free software under the GPL-3.0 license: the code is public and anyone can check what it does.

GOOD TO KNOW
• The app interface is currently in Italian; English is coming.
• Lume shows the networks' websites, not their apps: some features exist only in the apps (for example some video uploads). Post Mode covers those.
• Lume doesn't receive message notifications: that would need a server, and Lume deliberately has none.
• Blocking the original apps requires Screen Time authorization.

Lume is an independent project and is not affiliated with, sponsored or endorsed by Meta, Google, X, Reddit or Snap. Instagram, YouTube, X, Reddit, Facebook and Snapchat are trademarks of their respective owners.
```
Characters: 3035 / 4000

## Keywords (≤ 100 bytes, comma separated, no spaces)

```text
screen,time,addiction,focus,blocker,filter,feed,detox,digital,wellbeing,habit,distraction,night
```
Characters: 95 · UTF-8 bytes: 95 / 100

Notes: no network names or trademarked feature names; no "Lume" (already indexed via the name); no
words repeated from the main name ("social", "scroll"). "screen,time" are two generic words, not the
"Screen Time" product name.

## Category

- **Primary: Productivity**.
- **Secondary: Utilities** (Apple lists "web browsing" among its examples). Alternative: **Lifestyle**.
- Avoid **Health & Fitness**: apps in the EU/EEA, UK or U.S. with that category must complete the
  Regulated Medical Device declaration.
- Avoid **Social Networking**: it may suggest an official client.

## Age rating

Same answers as the Italian file (`listing-it.md`): Social Media, User-Generated Content and Messaging
and Chat = Yes; Unrestricted Web Access = No (other domains open in Safari); everything else = No/None.
Expected result: **13+** (Australia: **16+**).

## What's New

Apple: "What's New" is **not available for the first version**. Ready for 1.0.1:
```text
First release of Lume: filtered social websites, Screen Time blocking of the original apps, Post Mode, routines, on-device stats and a widget.
```
Characters: 142 / 4000

## URLs

| Field | Value | Required |
|---|---|---|
| Support URL | `https://github.com/AlessandroLoVerso/lume/issues` | Yes — must lead to actual contact information |
| Marketing URL | `https://github.com/AlessandroLoVerso/lume` | No |
| Privacy Policy URL (App Information) | `https://alessandroloverso.github.io/lume/privacy/` | Yes |

## Copyright

Apple adds the © symbol automatically; enter:
```text
2026 Alessandro Lo Verso
```

## Price

Free, no in-app purchases.

---

## Sources
- [App information — App Store Connect Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)
- [Platform version information — App Store Connect Help](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)
- [App Review Guidelines (2.3.7, 2.5.1, 5.2.1)](https://developer.apple.com/app-store/review/guidelines/)
- [Choosing a category](https://developer.apple.com/app-store/categories/)
- [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)
