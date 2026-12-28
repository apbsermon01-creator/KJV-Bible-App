# KJV Bible (stage 9)
Less repeated work in search, saving and theming (not yet timed on a phone).
Fixed: apostrophe search, a memorise crash. Added screen tests.
New: icon, splash screen, app name, data test, optional permanent signing.

## Permanent key (do this before sharing the app)
On a computer with Java: `keytool -genkeypair -v -keystore key.jks -alias bible -keyalg RSA -keysize 2048 -validity 10000`
Then `base64 -w0 key.jks` (Mac: `base64 -i key.jks`). In GitHub: Settings > Secrets and variables > Actions, add KEYSTORE_BASE64 (that output) and KEYSTORE_PASSWORD. Back up key.jks and never upload it to the repository.
New: audio with the phone voice. Leaving the Listen screen stops it.
New: Study tab (quiz, memory practice, topics, characters). Crossword not built yet.
New: prayer journal, Scripture prayers, 10 rotating devotionals (AI-written by Claude: review before sharing). Search is now in the top bar.
New: reading plans, custom plans, progress and streaks. Reminders are not built yet.
New: long-press to select several verses, collections, reading history.
Free, no ads, offline. Not yet compiled or device-tested.

## Build the APK on GitHub (no computer setup)
1. Create a repository and upload everything in this folder, including the hidden .github folder.
2. Actions tab > Build APK > Run workflow.
3. Download the kjv-bible-apk artifact, unzip, open app-release.apk on your phone and allow installing from that source.

On a computer: run the same three flutter commands listed in .github/workflows/apk.yml.

This test build uses a temporary debug signing key: a newer build may require uninstalling first, which erases bookmarks and notes. Set up a permanent key before sharing.

## Files
lib/main.dart (theme), lib/data.dart (text and local storage), lib/screens.dart (screens), assets/kjv.json (Bible).

## Text
From github.com/aruljohn/Bible-kjv (MIT). KJV is public domain in most countries; in the UK it is under Crown rights. Proofread against a second source before release.

## Plan
1 Reader, search, bookmarks, highlights, notes, verse of the day
2 Multi-select, collections, history (done; SQLite deferred)
3 Reading plans and streaks (done); reminders pending
4 Prayer journal, devotionals (done)
5 Quizzes, memorisation, topics, characters (done); crossword pending
6 Audio with phone voice (done); background controls pending
7 Icon, splash, signing, testing, performance

## Commentary
Offline: Ephesians 1 (assets/commentary.json, AI-drafted, needs review). Any verse: tap it > AI commentary.

## Other versions
Tagalog: Ang Dating Biblia 1905, public domain (github.com/scrollmapper/bible_databases).
Ilocano: Unlocked Literal Bible, © 2019 Door43 World Missions Community, CC BY-SA 4.0 (github.com/BibleCorps/ILO-B-ULB2019-cc-PSFM; converted to JSON, footnotes removed).

## AI search
Optional. Uses the user's own Gemini API key (free tier has limits; web search needs billing). Everything else works offline. Never put a key in this code.

AI now uses APInex (https://api.apinex.bond/v1) with the user's own key, replacing Gemini.

## Automatic backup
Uses Android Auto Backup. Restore needs builds signed with the same permanent key.

AI uses Gemini again with the user's own key.
