<p align="center">
  <img src="AppStore/AppIcon-1024.png" width="160" alt="Screw Word Quest app icon">
</p>

<h1 align="center">Screw Word Quest</h1>

<p align="center"><b>Unscrew letters. Spell words. Clear the board.</b><br>
A free, offline word puzzle for iPhone and iPad. No ads, no tracking, no in-app purchases.</p>

<p align="center">
  <a href="https://sameer348.github.io/SCREW-WORDS-PUZZLE/privacy.html">Privacy Policy</a> ·
  <a href="https://sameer348.github.io/SCREW-WORDS-PUZZLE/">Support</a>
</p>

## Screenshots

### iPhone
<p align="center">
  <img src="AppStore/Screenshots/iPhone-6.9/02_gameplay.png" width="200">
  <img src="AppStore/Screenshots/iPhone-6.9/04_hard_level.png" width="200">
  <img src="AppStore/Screenshots/iPhone-6.9/03_levels.png" width="200">
  <img src="AppStore/Screenshots/iPhone-6.9/01_home.png" width="200">
</p>

### iPad
<p align="center">
  <img src="AppStore/Screenshots/iPad-13/02_gameplay.png" width="300">
  <img src="AppStore/Screenshots/iPad-13/04_hard_level.png" width="300">
</p>

## Description

Grab your screwdriver and get ready to twist!

Screw Word Quest is a cozy word puzzle where every screw on the board holds a letter. Unscrew the right letters in the right order to spell the hidden words. Each word you find pulls its screws out, and empty planks crash off the board.

### Features
- 100 handcrafted levels, from Beginner to Expert
- Satisfying 3D-style screws, wooden planks and metal plates
- Locks, tight screws and move-limited challenge levels
- Hints, undo and shuffle when you get stuck
- Stars, coins, statistics and 11 achievements to unlock
- Relaxing original music and crunchy sound effects
- Works fully offline, so you can play anywhere
- Designed for iPhone and iPad

### Completely free
There are no ads, no in-app purchases, no subscriptions and no account. Every level and feature is free, and coins are earned only by playing.

### Your privacy
Screw Word Quest collects no data at all. There is no tracking, no analytics and no internet connection. Your progress stays on your device.

## Tech

Built with Swift 6 and SwiftUI and targets iOS 17+. No third-party dependencies, no network access.

## How the game works

- Every screw on the wooden board carries a letter. Tap a screw to unscrew it, and its letter flies into the word tray.
- Spell all of the hidden target words to clear the board. Each found word removes its screws. When a plank has no screws left, it falls off the board.
- **Locked screws** wear a steel hex cap with a number. That number is how many more words you must find before the cap opens.
- **Tight screws** (shown as ↻2 or ↻3) need extra taps before they come out.
- Tap a letter in the tray to screw it back in. The ✓ button checks other real English words and pays bonus coins for them.
- **Move-limited levels** (shown with a hand icon on the level map) fail when you run out of taps. You can retry, or spend coins for +5 moves.
- If you ever use letters in an order that would leave the board stuck, the game notices and opens every lock ("Pressure release"). No level can become impossible.

### Economy (all free, no purchases)
| Item | Cost |
|---|---|
| Hint (reveals a letter and points at its screw) | 20 coins |
| Undo | first 3 per level free, then 5 coins |
| Shuffle | first per level free, then 5 coins |
| +5 moves after failing | 30 coins |

You start with 150 coins. You earn more from each level (10–25 coins depending on tier), from stars (5 coins each), from a flawless bonus (10), from bonus words (2 each) and from 11 achievements (20–250 each). Replaying a level pays half its base reward.

## Project layout

```
ScrewWordQuest.xcodeproj        Xcode project (file-system synchronised groups)
Config/Info.plist               Extra Info.plist keys (launch screen, encryption flag)
ScrewWordQuest/
  App/                          App entry point, AppModel (navigation + services)
  Models/                       LevelData, PlayerProgress, Achievement
  GameEngine/                   PuzzleEngine (pure rules), ScoreCalculator + Economy
  WordEngine/                   Offline WordDictionary
  LevelManager/                 LevelRepository (loads levels.json)
  Persistence/                  ProgressStore (local JSON in Application Support)
  Audio/ Haptics/               AVFoundation sounds/music, UIKit haptics
  ViewModels/                   GameViewModel (engine ↔ UI, sounds, coins)
  Views/                        Splash, Home, Levels, Gameplay, Results, Settings, Tutorial, Statistics
  Components/                   Buttons, badges, background, confetti
  Utilities/                    Theme / palette
  Resources/                    levels.json, words.txt, sounds, music, Assets.xcassets, PrivacyInfo.xcprivacy
ScrewWordQuestTests/            Swift Testing unit tests (36 tests)
tools/                          Content generators (levels, dictionary, audio, icon, project)
AppStore/                       Store listing text, privacy policy, 1024 icon, iPhone + iPad screenshots
docs/                           GitHub Pages site: support page + privacy.html
```

The engine (`PuzzleEngine`) is a plain value type with no UI imports, so every rule can be unit tested. Undo works by snapshotting the engine state.

## Build and run

Requirements: Xcode 16 or newer (tested with Xcode 27 / Swift 6.4). The deployment target is iOS 17.0.

1. Open `ScrewWordQuest.xcodeproj`.
2. Select the **ScrewWordQuest** scheme and an iPhone simulator, then press Run.
3. To run on a real iPhone, choose your team under *Signing & Capabilities*. The bundle ID is `com.qurat.screwwordquest`; change it if you need to.

From the command line:

```bash
xcodebuild -project ScrewWordQuest.xcodeproj -scheme ScrewWordQuest -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Regenerating content

All content is original and generated by the scripts in `tools/`. The output is deterministic.

```bash
python3 tools/generate_content.py   # 100 levels + dictionary (uses macOS /usr/share/dict/web2)
python3 tools/generate_audio.py     # sound effects + music loop (needs macOS afconvert)
swift tools/generate_icon.swift     # app icon + launch logo
python3 tools/make_project.py       # rewrites the .xcodeproj
```

`generate_content.py` checks every level before writing: the letters must match the target words, every word must be in the dictionary, there must be no duplicate layouts, and solving the words in order must always be possible.

## Difficulty curve

| Levels | Tier | Words | Mechanics added |
|---|---|---|---|
| 1–10 | Beginner | 2 (3–4 letters) | basic screws |
| 11–30 | Easy | 3 (3–4 letters) | locks from 16, tight screws from 21, move limits every 5th |
| 31–60 | Medium | 3–4 (4–5 letters) | 1–2 locked words, move limits every 3rd |
| 61–80 | Hard | 4–5 (4–6 letters) | 2–3 locked words, 3-turn screws, move limits on even levels |
| 81–100 | Expert | 5–6 (5–7 letters) | most words locked, move limits on most levels |

## Privacy

The app makes no network requests and includes no third-party SDKs. It asks for no permissions. Progress is stored in a JSON file in the app's Application Support folder. `PrivacyInfo.xcprivacy` declares no tracking and no collected data. Fonts are the system rounded font, so no font files are bundled.

Privacy policy: https://sameer348.github.io/SCREW-WORDS-PUZZLE/privacy.html

## Known limitations

- The dictionary for bonus words is built from the public-domain Webster's 2nd list plus generated plurals. It accepts some rare words and misses some modern ones. Target words are always accepted.
- The 3D look comes from layered SwiftUI gradients and shadows rather than SceneKit. This keeps rendering cheap and smooth on older devices.
- Opening "How to Play" from the pause menu restarts the current level when you return.
