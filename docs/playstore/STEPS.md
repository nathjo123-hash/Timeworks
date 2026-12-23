# Getting Timeworks on the Play Store

Everything below is something only you can do. The build, the words and the pictures are ready.

## 1. Developer account
1. Sign up at play.google.com/console. It costs $25 once, and Google checks your ID.
2. A new personal account must run a closed test before it can go public: at least 12 people opted in for
   14 days in a row. Line up family, friends and people from work early.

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
On GitHub: Actions, Build Play Store release, Run workflow. When it finishes, download
`timeworks-play-release` from the bottom of the run and unzip it to get `timeworks.aab`.

## 4. Fill in the Play Console
1. Create app: Timeworks, Game, Free. The package name `com.nathjo.timeworks` is fixed for good once uploaded.
2. Copy the words from LISTING.md, upload the pictures, and use DATA_SAFETY.md for the questions.
3. Add your contact email to PRIVACY.md, put it at a public web address, and paste that address in.
4. Testing, Closed testing: upload timeworks.aab and add your testers.
5. After 14 days, apply for production access.

## 5. Reward ads (later, and only if you want them)
The game has two places for them: double coins for a finished job, and a full power bar. Neither shows until ads are
connected, so the first release has no ads and collects nothing. To connect them:
1. Make an AdMob account, add the app, and create a rewarded ad unit. That gives an app ID and an ad unit ID.
2. Give those two IDs to Claude. It then adds the ad plugin, the consent message UK and EU players must see, and
   test ads first.
3. Change the privacy policy, the data safety answers and "Contains ads" at the same time.

If the game is aimed at under-13s, Google's Families rules apply, which are much stricter about ads. The simplest
answer is an audience of 13 and over.
