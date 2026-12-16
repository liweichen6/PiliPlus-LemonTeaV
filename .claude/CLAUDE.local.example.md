<!--
Template for CLAUDE.local.md, your personal, gitignored notes for Claude in this repository.
Copy it to the repository root and fill it in:

    cp .claude/CLAUDE.local.example.md CLAUDE.local.md

Claude Code loads CLAUDE.local.md after CLAUDE.md. Everything that the privacy rule keeps out of
the repository (addresses, serials, local paths, account details) belongs here and nowhere else.
Delete the sections you don't need.
-->

# Local notes (not committed)

## Devices

| Placeholder | adb address (`ANDROID_SERIAL`) | Notes |
| :--- | :--- | :--- |
| `<physical-tv>` | `<ip>:5555` | Model, ABI (`armeabi-v7a` or `arm64-v8a`), signed in |
| `<vm-tv>` | `emulator-5554` | Android TV emulator, signed out |
| `<phone>` | USB serial | Model, ABI, signed in or out |
| `<phone-2>` | USB serial | Model, ABI, signed in or out |

* Network adb: `adb connect <ip>:<port>`. The TV asks to allow the computer the first time. With 无线调试 the port changes each time it is turned on (toggling the TV's Wi-Fi turns it off); `adb mdns services` finds it.
* Install the dev build: `adb -s <serial> install -r build/app/outputs/flutter-apk/app-release.apk`

## Paths on this machine

* Flutter SDK: `<path>` (fvm: `fvm flutter …`, or the SDK on `PATH`)
* Run folders for `tool/tv_m12` and `tool/tv_m17` (`M12_RUNS`): `<path outside the repository>`
* Keystore and `android/key.properties`: `<path>`. Claude never reads, prints or copies them.

## Test content

Videos and live rooms that are good for checks (BV IDs and room IDs are fine to commit; keep this list
here if they are personal):

* 4K HDR / Dolby Vision: `BV…`
* Vertical (9:16) and 4:3: `BV…`
* A live room above 1080p: `<room id>`

## How I like to work

* Hold pushes and pull requests until I ask.
* <for example: Answer in Chinese / English. Ask before any device run. Keep commits small.>
