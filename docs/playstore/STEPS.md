# Getting Timeworks on the Play Store

The build, words, pictures and form answers are ready. These steps are the ones only you can do, in order.

## 1. Developer account
1. Sign up at play.google.com/console as Four Off Games. It costs $25 once, and Google checks your ID.
2. A new personal account must run a closed test before going public: at least 12 people opted in for 14 days in a row.
   Ask 15 to 20, in case some drop out. They need Android phones and a Google account.

## 2. Signing key (on your PC, once)
1. Install Java 17 (Temurin, from adoptium.net), then open a Command Prompt.
2. Run this and choose a strong password when asked:
   `keytool -genkeypair -v -keystore timeworks-upload.jks -alias timeworks -keyalg RSA -keysize 2048 -validity 10000`
3. Turn it into text: `certutil -encodehex -f timeworks-upload.jks key.txt 0x40000001`
4. On GitHub: Timeworks, Settings, Secrets and variables, Actions, New repository secret. Add three:
   - `RELEASE_KEYSTORE_B64`: everything in key.txt
   - `RELEASE_KEYSTORE_USER`: `timeworks`
   - `RELEASE_KEYSTORE_PASSWORD`: your password
5. Keep the .jks file and password somewhere safe and delete key.txt. Never put them in the project or a chat.

## 3. Build it
On GitHub: Actions, Build Play Store release, Run workflow. When it finishes, download `timeworks-play-release` from the
bottom of the run and unzip it to get `timeworks.aab`. Until step 6 it shows Google's test ads, which is right for testing.

## 4. Fill in the Play Console
1. Create app: Timeworks, Game, Free. The package name `com.nathjo.timeworks` is fixed for good once uploaded.
2. Copy the words from LISTING.md, upload the pictures from docs/playstore/pictures, and use DATA_SAFETY.md for the forms.
3. Add a contact email and a website (see step 6 for the website).

## 5. The 14-day test
1. Testing, Closed testing: upload timeworks.aab, add your testers' emails, and send them the link.
2. After 14 days with at least 12 still in, apply for production access.
3. The Play Store version is signed differently from the APK on GitHub, so a phone with that one must uninstall it first,
   and uninstalling deletes its saved world.

## 6. Real ads
1. Make an account at admob.google.com. Add the app (Android) and create one ad unit of the **Rewarded** kind.
2. In AdMob: Privacy & messaging, European regulations, create the message for this app and publish it. Without it, no ads
   show in the UK or Europe.
3. Put the app ID (it has a ~) and the ad unit ID (it has a /) in project.godot under `[ads]`, or give them to Claude to put
   in. They aren't secret. Then build again as in step 3 and upload it.
4. Google also wants a website with a small file called app-ads.txt, to prove the app is yours. AdMob shows you the one line
   to put in it. The site's address goes in your store listing. Real ads only run fully once Google has checked that
   and reviewed the app, which happens after it is on the store.
5. Never tap your own real ads. Google closes accounts for it. The APK on GitHub always uses test ads, so use that yourself.
