# Scorekeeper · 점수판

A scoreboard for team-vs-team (조 vs 조) game events, such as socials, MTs and sports days. It runs offline on Windows and macOS, with nothing to install.

조별 대항 게임 행사용 점수판입니다. 설치 없이 Windows와 macOS에서 오프라인으로 실행됩니다.

## Download / 다운로드

Get the files from the [**Releases**](https://github.com/badudum/scorekeeper/releases/latest) page:

| Computer | File | How to run |
|---|---|---|
| Any (Windows / Mac / Linux) | `Scorekeeper.html` | Double-click it and it opens in your browser |
| Mac (app) | `Scorekeeper-mac.zip` | Unzip, then open `Scorekeeper.app` |

> **Mac: first launch.** The app isn't signed with an Apple Developer certificate, so macOS blocks it the first time.
> On newer macOS, go to **System Settings → Privacy & Security → Open Anyway**. On older macOS, **right-click the app → Open → Open**. You only do this once.

## Features / 기능

- **Flexible games.** Each game is set up by answering three questions:
  1. What do you record each round? Points, pick winner, finish order, a number (time / count / closest to a target), elimination, or tournament bracket.
  2. How many rounds? One, a set number, or open-ended.
  3. How does the result become event points? By rank (e.g. 7/6/5…), top team(s) all get equal points, or carry the game score directly.
- **Run games in order.** Previous / next game, then a final results screen.
- **Final results** show the overall winner and last place, plus a breakdown of where each team's points came from.
- **Easy fixes:** undo (Ctrl/⌘+Z), reset round, a full action log, and bonus/penalty points with a reason.
- **Ties share a rank** (1, 1, 3…) and get the same points.
- **Tools:** random number generator, team shuffle, tournament maker (random or manual matchups).
- **Projector mode** with a last-to-first reveal.
- **Excel export (.xlsx)**
- **Korean / English** switch.

## Your data / 데이터 저장

- **Saved automatically after every change**, so it survives refreshing or closing the window.
- **Restore points** are taken every 2 minutes and whenever a game finishes.
- **Browser:**
  - In Chrome or Edge you can connect a backup file that is updated automatically.
  - In other browsers, a backup `.json` file is downloaded whenever a game finishes.
- **Mac app:** everything is saved to `Documents/Scorekeeper/` (`autosave.json`, `Backups/`, `Excel/`).
- **Moving an event to another computer:** use *Save backup file* to save it, then *Import backup file* on the other computer.

## Building the Mac app / Mac 앱 빌드

Requires macOS with Xcode Command Line Tools (`xcode-select --install`).

```bash
./mac-app/build.sh
# output: mac-app/build/Scorekeeper.app and mac-app/build/Scorekeeper-mac.zip
```

The app is a small Swift wrapper (`mac-app/main.swift`) around `Scorekeeper.html`. Running it with `--selftest` runs an automated check.
