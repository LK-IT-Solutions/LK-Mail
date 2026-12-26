# Brand files

LK Mail uses the look of LK IT Solutions: deep green `#002917` and off-white `#F5F5F2`.

| File | Use |
| --- | --- |
| `lk-mail-logo-green.png` | The logo on a light background (the README in the light theme). |
| `lk-mail-logo-white.png` | The logo on a dark background (the README in the dark theme). |

The app icon sources are in `crates/desktop/data/icons/brand/`. `crates/desktop/data/icons/build.py` makes every app, tray and installer icon from them; the results are in `crates/desktop/data/icons/`.

`SpaceGrotesk-Bold.ttf` (SIL Open Font License 1.1, `OFL.txt`) comes from upstream: its README banner capture (`crates/app/tests/capture/ReadmeBanner.qml`) loads it.
