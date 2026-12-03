# Scorekeeper · 점수판

A scoreboard for team-vs-team (조 vs 조) game events, such as socials, MTs and sports days. It runs offline on Windows, macOS and Linux, as an installed app or as a single HTML file.

조별 대항 게임 행사용 점수판입니다. Windows, macOS, Linux에서 오프라인으로 실행됩니다 (설치형 앱 또는 HTML 파일 하나).

## Download / 다운로드

Get the installer for your computer from the [**latest release**](https://github.com/badudum/scorekeeper/releases/latest):

| Computer | File | How to install |
|---|---|---|
| **Windows** | `…_x64-setup.exe` | Run it and click through. No admin rights needed. |
| **Mac** | `…_universal.dmg` | Open it and drag Scorekeeper into Applications. |
| **Ubuntu / Debian** | `…_amd64.deb` | Double-click it, or run `sudo apt install ./Scorekeeper_*.deb` |
| **Fedora** | `…x86_64.rpm` | `sudo dnf install ./Scorekeeper-*.rpm` |
| **Any Linux** | `…_amd64.AppImage` | `chmod +x`, then run it |
| **No install** | `Scorekeeper.html` | Double-click it and it opens in your browser |

> **First launch.** The apps aren't signed with paid developer certificates.
> - **Windows:** "Windows protected your PC" → **More info** → **Run anyway**.
> - **Mac:** **System Settings → Privacy & Security → Open Anyway**. On older macOS, right-click → **Open**.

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
- **Desktop apps:** everything is saved to `Documents/Scorekeeper/` (`autosave.json`, `Backups/`, `Excel/`).
- **Moving an event to another computer:** use *Save backup file* to save it, then *Import backup file* on the other computer.

## Building / 빌드

The desktop apps are built with [Tauri](https://tauri.app) from the same `Scorekeeper.html`. The source is in `desktop/`.

**Automatic builds.** Pushing a tag such as `v1.2.0` makes GitHub Actions (`.github/workflows/release.yml`) build the Windows, macOS and Linux installers on their own operating systems. It self-tests each one and attaches them to a release.

```bash
git tag v1.2.0 && git push origin v1.2.0
```

**Local build.** Needs Node 22+ and Rust, plus the [Tauri prerequisites](https://v2.tauri.app/start/prerequisites/) for your OS.

```bash
cd desktop
npm ci
npx tauri build                          # installers for the current OS
./src-tauri/target/release/scorekeeper --selftest   # automated check (writes Documents/Scorekeeper/selftest.txt)
```

`mac-app/` contains an older macOS-only Swift wrapper, which the Tauri build has replaced.
