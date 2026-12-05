# GordoSimple Pro

Flutter app for generating El Gordo de la Primitiva combinations, checking recent
official results, and keeping combinations saved on the device.

## Features

- First-run welcome screen and a 4–6 digit PIN gate.
- Random or manually selected combinations: five numbers from 1 to 54 and a
  clave from 0 to 9.
- Recent draw history retrieved from SELAE.
- Local CSV/JSON draw import and frequency statistics for the trailing year.
- Saved combinations stored locally on the device.

SELAE may occasionally reject automated requests. The history screen reports
those errors and allows retrying. Imported and successfully retrieved draws are
stored on the device, so the history remains available offline.

On the history screen, tap the import icon and paste the contents of a `.csv` or
`.json` file. CSV accepts either `date;n1;n2;n3;n4;n5;clave` or
`date;combinacion`, with an optional header. Dates can use `YYYY-MM-DD` or
`DD/MM/YYYY`; SELAE JSON result arrays are also accepted. Statistics count the
five main numbers and the clave from draws in the last 12 months, including the
most and least frequent values. They describe past draws and do not predict or
improve the odds of winning.

## Build

```powershell
flutter pub get
flutter test
flutter build apk --release
```
