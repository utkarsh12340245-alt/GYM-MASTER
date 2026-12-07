# GYM MASTER Android

This project wraps the existing GYM MASTER HTML app in a Capacitor Android WebView and builds a test APK with GitHub Actions.

## Build APK with GitHub Actions

1. Upload the contents of this folder to the root of the `GYM-MASTER` GitHub repository (keep the `.github/workflows` folder).
2. Open the repository's **Actions** tab.
3. Select **Build GYM MASTER APK** and choose **Run workflow**, or push a commit to `main`.
4. When the workflow finishes successfully, open the run and download the `gym-master-debug-apk` artifact.
5. Extract the downloaded ZIP to get `app-debug.apk`, then install it on an Android test device.

## Important notes

- This is a debug/test APK, not a signed release for Play Store distribution.
- The current app stores its records in browser `localStorage` on that device. This is not cloud sync or a secure multi-device database. Back up records before uninstalling or changing devices.
- QR code creation currently loads QRCode.js from a CDN, so that feature needs internet access. Camera QR scanning uses the browser `BarcodeDetector` API, which may not be supported in every Android WebView/device. Manual attendance remains available; native QR scanning should be added and tested before relying on it for a gym.
- Test member photos, printing/receipts, camera permission, and backup/restore on the target Android device before real use.
