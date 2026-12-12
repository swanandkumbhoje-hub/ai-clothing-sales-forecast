# AI Clothing Sales Forecasting — Android Flutter project

## Features in this starter
- Sales dashboard: revenue, units sold, product count and monthly chart
- Clothing product management (add/delete)
- Manual sales entry
- CSV and Excel (.xlsx) import
- Monthly revenue forecast using a transparent linear-trend baseline
- Business insights: best seller, low-stock products and revenue estimate
- PDF sales report (Android print/share flow)
- Local SQLite storage

## Build the Android APK

### Windows
1. Install the Flutter SDK and Android Studio (including Android SDK/platform tools).
2. Extract this ZIP.
3. Open PowerShell in the extracted `ai_clothing_sales_forecast` folder.
4. Run:
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\build_apk.ps1
   ```

### macOS / Linux
1. Install Flutter and the Android SDK.
2. Open a terminal in this folder.
3. Run:
   ```bash
   ./build_apk.sh
   ```

The build script creates the Android platform wrapper if it is missing, downloads Flutter dependencies, and builds the release APK. Output:
`build/app/outputs/flutter-apk/app-release.apk`

You can also run `flutter run` after the first build setup.

## CSV / Excel format
The CSV or first Excel worksheet must contain these exact headers:
`product,category,quantity,unitPrice,date`

Example:
```csv
product,category,quantity,unitPrice,date
Cotton Shirt,Shirts,4,599,2026-12-01
Denim Jeans,Jeans,2,1199,2026-12-02
```
Dates must be `YYYY-MM-DD`. Excel import reads the first worksheet.

## Forecasting and inventory limitations
- The sales forecast is a baseline linear regression over monthly revenue. It is an estimate, not a trained deep-learning model.
- Inventory insight is an indicative benchmark, not a product-wise reorder prediction model.
- Sales entry/import does not automatically deduct stock. Reconcile stock, returns and purchases before using insights for real purchasing decisions.
- Test on your Android device and validate imported data and PDF output before using the app in a live shop.
