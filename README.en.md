<p align="center"><img src="docs/diktuj-en.png" alt="Diktuj, a dictation keyboard for iPhone. Illustration of the keyboard with a microphone." width="100%"></p>

<p align="center">
  <a href="https://github.com/Berwiin/ios_dictation_advance/releases/latest/download/Diktuj.ipa"><img src="https://img.shields.io/badge/iPhone-Download_IPA-ee6a1c?style=for-the-badge&logo=apple&logoColor=white" alt="Download for iPhone"></a>
  <a href="https://github.com/Berwiin/ios_dictation_advance/releases/latest/download/Diktuj-Mac-AppleSilicon.dmg"><img src="https://img.shields.io/badge/Mac_Apple_silicon-Download_DMG-22160c?style=for-the-badge&logo=apple&logoColor=white" alt="Download for Mac"></a>
</p>

<p align="center"><a href="README.md">Česky</a> · <b>English</b> · <a href="https://ko-fi.com/martinfilip">Support</a></p>

A dictation keyboard for iPhone and a menu bar app for Mac. Speak, and punctuated text is inserted right where you are typing: Messages, Notes or Mail.

## Features

* **Dictates inside the keyboard**, without jumping to another app.
* **Dictates in about 100 languages.** Which ones work, and how well, depends on the service your key belongs to. A button on the keyboard switches between your first language, your second one and automatic detection.
* **The app speaks 12 languages:** Czech, Slovak, English, German, Polish, Ukrainian, French, Spanish, Italian, Portuguese, Chinese and Japanese. Translation fixes are welcome in `Shared/Translations.json`.
* **Four services with a free tier or credit.** If one fails or runs out, the next one you have a key for is used.
* **Undo the last dictation**, and resend a recording after an error.

## Install on iPhone

You need iOS 17 or later and SideStore.

1. Download `Diktuj.ipa` and open it in SideStore. If it asks about App Extensions, **keep them**, the keyboard is an extension.
2. Open Diktuj, pick a service, paste its key and allow the microphone.
3. Go to Settings, General, Keyboard, Keyboards, Add New Keyboard and choose **Diktuj**. Then tap it and turn on **Allow Full Access**.
4. While typing, switch to Diktuj with the globe, tap the microphone and speak. Tap again to insert the text.

## Install on Mac

You need a Mac with Apple silicon and macOS 14 or later.

1. Open `Diktuj-Mac-AppleSilicon.dmg` and drag Diktuj to Applications.
2. The app is not notarized, so macOS blocks it the first time. Allow it in System Settings, Privacy & Security, **Open Anyway**.
3. Click the microphone in the menu bar, paste a key and allow the microphone and Accessibility.
4. Hold <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> anywhere and speak. Release to insert the text.

## Free services

| Service | What is free | Key |
|---|---|---|
| Groq Whisper | up to 8 hours of audio a day | [console.groq.com](https://console.groq.com/keys) |
| Google Gemini | free tier with limits, data is used to improve products | [aistudio.google.com](https://aistudio.google.com/apikey) |
| ElevenLabs Scribe | about 4.5 hours a month, non commercial | [elevenlabs.io](https://elevenlabs.io/app/settings/api-keys) |
| Deepgram Nova | one time 200 dollar credit | [console.deepgram.com](https://console.deepgram.com) |

As of December 2026. Services change their limits.

## Privacy

Recordings go straight to the service you choose and, if it fails, to the others you have a key for. Diktuj has no server of its own. Keys are stored in the device Keychain.

## Good to know

* This is an early version. Report problems in [Issues](https://github.com/Berwiin/ios_dictation_advance/issues), ideally with the exact message from the keyboard.
* A recording can last up to 3 minutes on iPhone and 10 minutes on Mac.
* iOS does not offer third party keyboards in password fields.

To build it yourself on a Mac with Xcode and Homebrew, run `bash scripts/build_ipa.sh` or `bash scripts/build_mac.sh`.

In-keyboard recording is based on [ios-keyboard-dictation](https://github.com/stephancill/ios-keyboard-dictation) (MIT), see [THIRD_PARTY.md](THIRD_PARTY.md).

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/kofi-en.svg" width="760" alt="This project runs on coffee. Support it on Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center">⭐ <a href="https://github.com/Berwiin/ios_dictation_advance">A star on GitHub helps too.</a></p>
