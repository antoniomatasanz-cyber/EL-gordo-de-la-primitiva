# GordoSimple Pro

Flutter app for generating El Gordo de la Primitiva combinations, checking recent
official results, and keeping combinations saved on the device.

## Features

- First-run welcome screen and a 4–6 digit PIN gate.
- Random or manually selected combinations: five numbers from 1 to 54 and a
  clave from 0 to 9.
- Recent draw history retrieved from SELAE.
- Saved combinations stored locally on the device.

SELAE may occasionally reject automated requests. The history screen reports
those errors and allows retrying; it does not invent or substitute results.
Generated combinations do not predict or improve the odds of winning.

## Build

```powershell
flutter pub get
flutter test
flutter build apk --release
```
