# Diktuj

**Česky** · [English](#english)

Klávesnice pro iPhone na diktování. Přepneš na ni glóbusem, klepneš na mikrofon, mluvíš a text se i s čárkami a otazníky vloží tam, kde píšeš. Přepisuje Whisper přes Groq, který má bezplatný tarif.

1. V **Releases** stáhni `Diktuj.ipa` a otevři ji v SideStore. Když se zeptá na App Extensions, **nech je**, klávesnice je rozšíření.
2. Otevři Diktuj, vlož bezplatný klíč z console.groq.com/keys a povol mikrofon.
3. Nastavení, Obecné, Klávesnice, Klávesnice, Přidat novou klávesnici, **Diktuj**. Pak na ni klepni a zapni **Povolit plný přístup**.

Tlačítko vpravo nahoře přepíná jazyk diktování CZ, EN, AUTO. Levé tlačítko při nahrávání ruší, po chybě pošle nahrávku znovu, jinak vezme zpět poslední diktát. Jedna nahrávka má nejvýš 5 minut.

Klíč je jen v Klíčence telefonu, do repozitáře nepatří. Vlastní build na Macu: `bash scripts/build_ipa.sh`.

## English

A dictation keyboard for iPhone. Switch to it with the globe key, tap the microphone, speak, and punctuated text is inserted where you are typing. Transcription runs on Whisper through Groq, which has a free tier.

1. Download `Diktuj.ipa` from **Releases** and open it in SideStore. If it asks about App Extensions, **keep them**, the keyboard is an extension.
2. Open Diktuj, paste a free key from console.groq.com/keys and allow the microphone.
3. Settings, General, Keyboard, Keyboards, Add New Keyboard, **Diktuj**. Then tap it and turn on **Allow Full Access**.

Requires iOS 17 or later. Third party license: `THIRD_PARTY.md`.
