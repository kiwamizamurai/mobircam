<p align="center"><img src="docs/logo.png" width="160" alt="mobircam logo"></p>

<h1 align="center">mobircam</h1>

`mobircam` is a macOS app for the Guide MobIR Air / CB360 USB thermal camera: live thermal video, per-pixel temperature estimates, hot and cold spot tracking, and PNG export.

The manufacturer ships apps for phones only. `mobircam` talks to the camera over USB bulk transfers, so the same camera works on a Mac. No root, no kernel extension, no third-party runtime, no network access.

## Contents

- [Compatible hardware](#compatible-hardware)
- [Install](#install)
- [Usage](#usage)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Command line](#command-line)
- [How it works](#how-it-works)
- [Troubleshooting](#troubleshooting)
- [Development](#development)
- [Credits and license](#credits-and-license)

## Compatible hardware

| Camera | USB ID | Status |
|---|---|---|
| [Guide MobIR Air](https://www.guideir.com/products/mobile-accessories/mobir-air-series), USB-C (Android) version | `0525:a4a0` | Tested on one unit |
| Guide CB360 | `0525:a4a0`, `0525:a4a1` | Supported by the project this one is based on, not tested here |

Buy the **USB-C** version. The iOS version of the MobIR Air has a Lightning connector and has not been tested.

### Where to buy

| Shop | Link |
|---|---|
| Manufacturer | [MobIR Air product page](https://www.guideir.com/products/mobile-accessories/mobir-air-series) |
| MonotaRO (Japan) | [MobIR, Android USB Type-C](https://www.monotaro.com/g/06246536/) |
| AliExpress | [search "MobIR Air"](https://www.aliexpress.com/w/wholesale-mobir-air.html) |
| Rakuten (Japan) | [search "MobIR Air"](https://search.rakuten.co.jp/search/mall/MobIR+Air/) |
| eBay, including used | [search "guide mobir air"](https://www.ebay.com/sch/i.html?_nkw=guide+mobir+air) |

Check that the listing says **Android / Type-C** before ordering. These are not affiliate links, and this project has no relationship with any of the shops.

To check a camera you already have, plug it in and run:

```sh
ioreg -p IOUSB -l | grep -E '"idVendor"|"idProduct"'
```

The camera shows `idVendor = 1317` and `idProduct = 42144` or `42145`.

## Install

Requires macOS 13 or later.

With Homebrew:

```sh
brew install --cask kiwamizamurai/tap/mobircam
```

From a release: download `mobircam-<version>-macos-universal.zip` from the [Releases](../../releases) page, check it against the `.sha256` file and move `mobircam.app` to `/Applications`.

The app is ad-hoc signed, not notarized. If Gatekeeper blocks it, run `xattr -dr com.apple.quarantine /Applications/mobircam.app`.

From source (Swift 5.9 or later):

```sh
scripts/make-app.sh
open dist/mobircam.app
```

## Usage

Plug in the camera and open the app. The video fills the window; the readings and the toolbar appear while the pointer is over it.

| Control | What it does |
|---|---|
| Freeze | Holds the current image |
| Calibrate | Closes the shutter for a moment to remove sensor noise. Also runs every 30 seconds |
| Copy / Save | Copies the image or saves it as PNG |
| Color dots | Iron, white hot, black hot, rainbow |
| Settings | Mirror, flip, hot/cold markers, ℃ / ℉, language |

The top of the window shows the minimum, center and maximum temperatures. Hover over the image to read any point.

The interface is available in English, 日本語, 简体中文 and 한국어.

## Keyboard shortcuts

| Key | Action |
|---|---|
| Space | Freeze / resume |
| ⌘R | Calibrate |
| ⌘C | Copy image |
| ⌘S | Save as PNG |
| ⌘1 – ⌘4 | Palette |

## Command line

Save a single photo without opening the window:

```sh
/Applications/mobircam.app/Contents/MacOS/mobircam snap photo.png
```

## How it works

The camera takes short text commands over a USB bulk endpoint and streams 120×90 frames.

| Command | Purpose |
|---|---|
| `StartX=1` / `StopX=1` | Start and stop video |
| `ShutterOff=1` / `ShutterOn=1` | Close and open the shutter |
| `DoNUC=1` | Run the sensor correction |
| `SetDetectIndex=` | Select the calibration table for the current sensor temperature |
| `GetArmParam=` | Read calibration data |

Nothing is written to the camera's stored data.

Temperatures are estimates and their accuracy has not been verified. Do not use them for medical or health decisions.

## Troubleshooting

| Symptom | What to try |
|---|---|
| "Camera not found" | Replug the camera. Only one program can use it at a time |
| "No video" | Replug the camera |
| A clicking sound every 30 seconds | That is the shutter calibration |

## Development

```sh
swift test
```

- `Sources/MobirKit`: USB transport, camera commands, frame parsing, temperature math
- `Sources/mobircam`: SwiftUI app

Pushing a `v*` tag builds a universal app and publishes it as a GitHub release.

## Credits and license

The USB protocol, correction and temperature math were rewritten in Swift based on [100apps/cb360-pc-thermal](https://github.com/100apps/cb360-pc-thermal) (GPL-3.0, commit 1dd7707). This project is licensed under [GPL-3.0](LICENSE).

Unofficial software, not affiliated with the manufacturer.
