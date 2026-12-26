# Changelog

All notable changes to RowMetrics are listed here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions: [SemVer](https://semver.org/).

## [Unreleased]

### Added
- Choice of activity type, "Indoor rowing" or "Cardio": asked on first launch, shown on the start screen, changed with MENU or in the app settings.
  In "Indoor rowing" the watch also counts strokes and Garmin Connect shows its figures, often wrong since firmware 19.23; in "Cardio" only the RowMetrics figures are saved.
- Store release notes (`store/whats-new.md`).
- Apache 2.0 license, `NOTICE.md`, `THIRD-PARTY-LICENSES.md` and this changelog.
- CI: lint and strict build for every watch on each push; signed store package attached to each GitHub release.

## [1.1.1] - 2026-12-18

### Added
- Forerunner 970 and 51 more watches (65 in all): every round-screen watch with Connect IQ 5 or later.
  Connect IQ 3.x watches stay unsupported (their virtual machine limits a method to 9 parameters).

## [1.0.0] - 2026-11-12

First release of **RowMetrics**: strokes detected with the watch accelerometer, recorded as an
indoor rowing activity in Garmin Connect, with cadence, time, heart rate, calories, total strokes,
average cadence and manual laps. Detection sensitivity setting. English and French.
