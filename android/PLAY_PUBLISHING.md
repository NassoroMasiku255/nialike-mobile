# Google Play publishing notes

## Upload key

Generate a private upload key and save it outside the repository backup set:

```sh
keytool -genkeypair -v -keystore android/nialike-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nialike-upload
```

The command prompts for passwords and certificate details. Do not send passwords in chat. Back up the JKS file and passwords securely; losing the upload key can block future updates unless Play's upload-key reset process is used.

Copy `android/key.properties.example` to `android/key.properties`, set the actual store password, key password and alias, and keep both that file and the JKS private. `android/.gitignore` already excludes `key.properties` and JKS files. Then build the Play upload artifact:

```sh
flutter build appbundle --release
```

The AAB is written to `build/app/outputs/bundle/release/app-release.aab`. Upload it to Play Console and enroll in Play App Signing when prompted. The Play app-signing key and local upload key have different roles.

If `key.properties` is absent, this project intentionally does not assign the debug certificate to release builds. Do not upload a debug-signed or unsigned artifact.

## Versioning

Before each upload, increase the `+N` build number in `pubspec.yaml` (currently `1.0.0+1`). Package name `co.tz.nialike.nialike` is permanent after the app is created in Play Console.

## Camera permission

The app requests `CAMERA` only to scan guest QR codes at check-in. Guests can also be checked in by typing the guest ID. The privacy policy describes this use, so deploy the updated policy before submitting.
