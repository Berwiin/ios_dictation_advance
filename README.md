<p align="center"><img src="docs/diktuj-cs.png" alt="Diktuj, diktovací klávesnice pro iPhone. Ilustrace klávesnice s mikrofonem." width="100%"></p>

<p align="center">
  <a href="https://github.com/Berwiin/ios_dictation_advance/releases/latest/download/Diktuj.ipa"><img src="https://img.shields.io/badge/iPhone-Stáhnout_IPA-ee6a1c?style=for-the-badge&logo=apple&logoColor=white" alt="Stáhnout pro iPhone"></a>
  <a href="https://github.com/Berwiin/ios_dictation_advance/releases/latest/download/Diktuj-Mac-AppleSilicon.dmg"><img src="https://img.shields.io/badge/Mac_Apple_silicon-Stáhnout_DMG-22160c?style=for-the-badge&logo=apple&logoColor=white" alt="Stáhnout pro Mac"></a>
</p>

<p align="center"><b>Česky</b> · <a href="README.en.md">English</a> · <a href="https://ko-fi.com/martinfilip">Podpořit</a></p>

Diktovací klávesnice pro iPhone a aplikace do horní lišty na Macu. Mluvíš a text se i s interpunkcí vloží tam, kde právě píšeš: do Zpráv, Poznámek nebo mailu.

## Co umí

* **Diktuje přímo v klávesnici**, bez přeskakování do jiné aplikace.
* **Diktuje zhruba ve 100 jazycích.** Které fungují a jak dobře, záleží na službě, ke které máš klíč. Tlačítko na klávesnici přepíná první jazyk, druhý jazyk a automatické rozpoznání.
* **Aplikace ve 12 jazycích:** čeština, slovenština, angličtina, němčina, polština, ukrajinština, francouzština, španělština, italština, portugalština, čínština a japonština.
* **Čtyři služby s bezplatným tarifem nebo kreditem.** Když jedna selže nebo jí dojde limit, použije se další, ke které máš klíč.
* **Vrátí poslední diktát** a po chybě pošle nahrávku znovu.

## Instalace na iPhone

Potřebuješ iOS 17 nebo novější a SideStore.

1. Stáhni `Diktuj.ipa` a otevři ji v SideStore. Když se zeptá na App Extensions, **nech je**, klávesnice je rozšíření.
2. Otevři Diktuj, vyber službu, vlož její klíč a povol mikrofon.
3. Jdi do Nastavení, Obecné, Klávesnice, Klávesnice, Přidat novou klávesnici a vyber **Diktuj**. Pak na ni klepni a zapni **Povolit plný přístup**.
4. Při psaní přepni glóbusem na Diktuj, klepni na mikrofon a mluv. Druhé klepnutí text vloží.

## Instalace na Mac

Potřebuješ Mac s Apple silicon a macOS 14 nebo novější.

1. Otevři `Diktuj-Mac-AppleSilicon.dmg` a přetáhni Diktuj do Aplikací.
2. Aplikace není notarizovaná, takže ji macOS napoprvé zablokuje. Povolíš ji v Nastavení systému, Soukromí a zabezpečení, **Přesto otevřít**.
3. V horní liště klepni na mikrofon, vlož klíč a povol mikrofon a Zpřístupnění.
4. Kdekoli podrž <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> a mluv. Po puštění se text vloží.

## Bezplatné služby

| Služba | Co je zdarma | Klíč |
|---|---|---|
| Groq Whisper | až 8 hodin zvuku denně | [console.groq.com](https://console.groq.com/keys) |
| Google Gemini | bezplatný tarif s limity, data slouží ke zlepšování služeb | [aistudio.google.com](https://aistudio.google.com/apikey) |
| ElevenLabs Scribe | asi 4,5 hodiny měsíčně, jen nekomerčně | [elevenlabs.io](https://elevenlabs.io/app/settings/api-keys) |
| Deepgram Nova | jednorázový kredit 200 dolarů | [console.deepgram.com](https://console.deepgram.com) |

Stav z prosince 2026, limity si služby mění.

## Soukromí

Nahrávka jde přímo do služby, kterou si vybereš, a při její chybě i do dalších, ke kterým máš klíč. Diktuj nemá vlastní server. Klíče jsou uložené v Klíčence zařízení.

## Dobré vědět

* Jde o ranou verzi. Chybu nahlas v [Issues](https://github.com/Berwiin/ios_dictation_advance/issues), ideálně s přesným zněním hlášky z klávesnice.
* Jedna nahrávka má nejvýš 3 minuty na iPhonu a 10 minut na Macu.
* V polích pro hesla iOS cizí klávesnice nenabízí.

<details>
<summary><b>Vlastní sestavení</b></summary>

Na Macu s Xcode a Homebrew:

```bash
bash scripts/build_ipa.sh   # Diktuj.ipa
bash scripts/build_mac.sh   # Diktuj-Mac-AppleSilicon.dmg
```

Na GitHubu se obojí sestaví samo po změně kódu, nebo ručně přes Actions, IPA, Run workflow.

| Složka | Obsah |
|---|---|
| `Keyboard` | klávesnice pro iPhone |
| `App` | aplikace pro iPhone s nastavením |
| `Mac` | aplikace do horní lišty |
| `Shared`, `SharedUI` | přepis, klíče a společné prvky |
| `Shared/Translations.json` | překlady aplikace, opravy jsou vítané |

</details>

Nahrávání v klávesnici vychází z projektu [ios-keyboard-dictation](https://github.com/stephancill/ios-keyboard-dictation) (MIT), viz [THIRD_PARTY.md](THIRD_PARTY.md).

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/kofi-cs.svg" width="760" alt="Tenhle projekt běží na kafe. Podpoř ho na Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center">⭐ <a href="https://github.com/Berwiin/ios_dictation_advance">Pomůže i hvězdička na GitHubu.</a></p>
