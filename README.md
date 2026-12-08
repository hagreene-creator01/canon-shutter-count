# Canon Shutter Count

A small, free Mac app that reads the shutter count (number of shots taken) from a Canon EOS DSLR over USB, and tells you how much of the shutter's rated life has been used.

```
Canon EOS 70D

Shutter count: 96,547
Rated life used: 97% (of about 100,000)
Usage: VERY HIGH
```

It's a thin wrapper around [gphoto2](http://www.gphoto.org/), the open-source camera tool, with plain dialog boxes so you don't need to use Terminal.

## Which cameras work?

gphoto2 can only show the count if the camera itself reports it over USB. There's no official list, so this is based on what users have reported. If you try another model, please open an issue saying whether it worked.

| Result | Models |
|---|---|
| Reported working | 450D (XSi), 500D (T1i), 550D (T2i), 600D (T3i), 1000D (XS), 50D, 60D, 70D, 6D, 7D, 7D Mark II, 5D Mark II, 5D Mark III, 1D X |
| Reported not working | 350D (XT), 400D (XTi), original 5D, 5D Mark IV and newer |
| Probably works, untested | Other Canon EOS models from about 2008 to 2015 |

Notes:
- 600D: one user reported that the count only updated after switching the camera off and on.
- 5D Mark II: most reports work, but one user got an error.

## Install

1. Install [Homebrew](https://brew.sh) if you don't already have it.
2. In Terminal, run `brew install gphoto2`.
   - If you get "/opt/homebrew is not writable", run `sudo chown -R $(whoami) /opt/homebrew` first, then try again.
3. Download `Canon-Shutter-Count.zip` from [Releases](../../releases), unzip it, and drag **Canon Shutter Count** into Applications.
4. The first time, **right-click the app and choose Open**. The app isn't signed by Apple, so macOS asks you to confirm once.

If gphoto2 is missing, the app tells you and offers to install it.

## Use

1. Turn the camera's **Wi-Fi off**, if it has Wi-Fi. Canon disables USB while Wi-Fi is on.
2. Plug the camera in with a USB **data** cable, pushed all the way in, and turn it on.
3. Open the app and click **Check**.

## Usage levels

The percentage compares the count with the shutter's approximate rated life:

| Level | Rated life used |
|---|---|
| Low | under 25% |
| Moderate | 25–50% |
| High | 50–75% |
| Very high | 75–100% |
| Past rated life | over 100% |

Rated life used for each model (approximate, commonly cited figures):

| Shots | Models |
|---|---|
| 400,000 | 1D X, 1Ds Mark III |
| 300,000 | 1D Mark III, 1D Mark IV |
| 200,000 | 7D Mark II |
| 150,000 | 7D, 5D Mark II/III/IV, 5DS |
| 100,000 | 6D, 40D, 50D, 60D, 70D, 80D, 90D, 77D, original 5D |
| 100,000 (rough estimate) | Rebel / Kiss / xxxD / xxxxD models and anything not listed |

A rated life is an average, not an expiry date. Many shutters go well past it, and some fail earlier. Corrections to these figures are welcome.

## Troubleshooting

- **"No camera found"**: Check the cable is pushed all the way in, the camera is on, and Wi-Fi is off. Try a different cable, because some only charge. Check that `gphoto2 --auto-detect` in Terminal lists the camera.
- **"Camera is busy"**: Quit Photos, Image Capture, Lightroom and EOS Utility, then unplug and re-plug the camera. The app automatically stops macOS's own camera helper (`ptpcamerad`), which normally grabs the camera.
- **"Doesn't report a shutter count"**: That model doesn't expose it over USB. See the table above.
- A log of each run is saved in `~/Library/Logs/Canon-Shutter-Count.log`.

## How it works

The app runs:

```
gphoto2 --get-config /main/status/shuttercounter
```

This reads the Canon EOS PTP property `0xD1AC` (EOS_ShutterCounter). The whole app is one shell script, [`src/ShutterCount.sh`](src/ShutterCount.sh), with AppleScript dialogs. Running `./build.sh` assembles the `.app` and the release zip in `dist/`.

## Licence

MIT. See [LICENSE](LICENSE). This project isn't affiliated with Canon.
