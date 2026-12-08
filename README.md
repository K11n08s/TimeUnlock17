# TimeUnlock17

Unlock your iPhone by typing the **current time** on the Lock Screen.

If it's 14:32, enter `1432` and your device unlocks. Your real passcode still works too.

Built for **rootless jailbreaks** (Dopamine) on **iOS 15 – 17**.

## Features

- Unlock with the current time (`HHmm`)
- 12-hour or 24-hour format
- Minute offset: add or subtract minutes so the code isn't simply the clock (e.g. `+7` → at 14:32 the code is `1439`)
- Suffix digits for 6-digit passcodes (e.g. suffix `00` → `143200`)
- The previous minute is also accepted, in case the clock ticks over while you type
- Settings page in the Settings app, applied instantly (no respring needed)

## Requirements

- iOS 15.0 – 17.x
- Rootless jailbreak (e.g. Dopamine)
- `mobilesubstrate` (ElleKit) and `preferenceloader`

## Installation

### Option A: Build with GitHub Actions (no Mac needed)

1. Fork or upload this repository to GitHub.
2. Make sure `.github/workflows/build.yml` is present.
3. Open the **Actions** tab and run **Build .deb** (it also runs on every push).
4. When the run finishes, download the **TimeUnlock17-deb** artifact and unzip it.
5. Install the `.deb` with Sileo or Filza, then respring.

### Option B: Build locally with Theos

```sh
export THEOS=~/theos
make package FINALPACKAGE=1
```

The package is written to `packages/`.

## Setup

1. Open **Settings → TimeUnlock17**.
2. Enter your **real passcode**.
3. If your passcode is 6 digits, enter a 2-digit **suffix** (the time code must be the same length as your passcode, because the keypad submits automatically when it's full).
4. Choose 12h / 24h and an optional minute offset.
5. Turn on **Enabled**.

## How it works

The tweak hooks the passcode entry view in SpringBoard (`SBUIPasscodeLockViewBase -passcode`). When the entered digits match the current time code, it passes your stored real passcode to iOS instead. The device is still unlocked by iOS's normal passcode check. The tweak never bypasses it.

## Security notes

- Your real passcode is stored **unencrypted** in `/var/mobile/Library/Preferences/com.timeunlock17.prefs.plist`. Anything with root access on the device can read it.
- Anyone who knows you use this tweak can unlock your phone by looking at the clock. Using a minute offset helps.
- After a reboot, the jailbreak isn't active, so you'll need your real passcode until you re-jailbreak.

## Troubleshooting

For troubleshooting, set `TU_DEBUG` to `1` in `Tweak.x` and rebuild. The tweak then writes a debug log to `/var/mobile/Documents/TimeUnlock17.log` (open it with Filza). It records which views were hooked, whether settings were loaded, and every passcode attempt — only lengths and match results, never the digits. Logging is off by default.

If the time code doesn't unlock the device, or SpringBoard misbehaves, reboot into Dopamine safe mode, uninstall the tweak, and open an issue with your iOS version and the log file.

## Project structure

```
Tweak.x                   Hook logic
TimeUnlock17.plist        Injection filter (SpringBoard)
control                   Package metadata
Makefile                  Theos build file
prefs/                    Settings bundle
.github/workflows/        GitHub Actions build
```

## License

MIT
