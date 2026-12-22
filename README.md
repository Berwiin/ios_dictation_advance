# Diktuj

**Česky** · [English](#english)

Klávesnice pro iPhone na diktování. Přepneš na ni glóbusem, klepneš na mikrofon, mluvíš a text se i s čárkami a otazníky vloží tam, kde píšeš. Přepisuje jedna ze čtyř služeb s bezplatným tarifem nebo kreditem: Groq Whisper, Google Gemini, ElevenLabs Scribe nebo Deepgram Nova. Když jedné dojde limit, použije se další, ke které máš klíč. Je tu i verze pro Mac s Apple silicon.

1. V **Releases** stáhni `Diktuj.ipa` a otevři ji v SideStore. Když se zeptá na App Extensions, **nech je**, klávesnice je rozšíření.
2. Otevři Diktuj, vyber službu, vlož její klíč a povol mikrofon.
3. Nastavení, Obecné, Klávesnice, Klávesnice, Přidat novou klávesnici, **Diktuj**. Pak na ni klepni a zapni **Povolit plný přístup**.

Tlačítko vpravo nahoře přepíná jazyk diktování CZ, EN, AUTO. Levé tlačítko při nahrávání ruší, po chybě pošle nahrávku znovu, jinak vezme zpět poslední diktát. Jedna nahrávka má nejvýš 3 minuty.

### Mac (Apple silicon, macOS 14 a novější)

1. Otevři `Diktuj-Mac-AppleSilicon.dmg` a přetáhni Diktuj do Aplikací.
2. Aplikace není notarizovaná, takže ji macOS napoprvé zablokuje. Povol ji v Nastavení systému, Soukromí a zabezpečení, **Přesto otevřít**.
3. V horní liště klepni na mikrofon, vlož klíč a povol mikrofon a Zpřístupnění.
4. Kdekoli podrž ⌃⌥D a mluv. Po puštění se text vloží. Krátké klepnutí nahrávání zapne a další vypne.

Klíče jsou jen v Klíčence, do repozitáře nepatří. Vlastní build na Macu: `bash scripts/build_ipa.sh` a `bash scripts/build_mac.sh`.

## English

A dictation keyboard for iPhone. Switch to it with the globe key, tap the microphone, speak, and punctuated text is inserted where you are typing. Transcription runs on Groq Whisper, Google Gemini, ElevenLabs Scribe or Deepgram Nova, all with a free tier or credit. If one runs out, the next service you have a key for is used.

1. Download `Diktuj.ipa` from **Releases** and open it in SideStore. If it asks about App Extensions, **keep them**, the keyboard is an extension.
2. Open Diktuj, pick a service, paste its key and allow the microphone.
3. Settings, General, Keyboard, Keyboards, Add New Keyboard, **Diktuj**. Then tap it and turn on **Allow Full Access**.

**Mac (Apple silicon, macOS 14 or later):** open the DMG, drag Diktuj to Applications, allow it in System Settings, Privacy & Security, Open Anyway. Add a key from the menu bar icon, allow the microphone and Accessibility, then hold ⌃⌥D anywhere and speak.

The iPhone version requires iOS 17 or later. Third party license: `THIRD_PARTY.md`.
