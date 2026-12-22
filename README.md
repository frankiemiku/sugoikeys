# SugoiKeys

Tastiera per iPhone che mentre scrivi in italiano mostra la parola in giapponese nella barra dei suggerimenti. Scrivi "gatto" e compare 猫.

<p>
  <img src="screenshot/kaomoji.webp" width="300" alt="La tastiera chiara con il pannello delle kaomoji animali aperto; nel campo di testo c'è scritto 猫 (=ↀωↀ=)">
  <img src="screenshot/dark.webp" width="300" alt="La tastiera con la skin dark">
</p>

Il pallino rosa a sinistra della barra cambia scrittura:

| Pallino | Scrittura | gatto |
|---|---|---|
| ro | romaji | neko |
| か | hiragana e katakana | ねこ |
| 漢 | kanji e kana | 猫 ねこ |

Toccando un suggerimento, la parola italiana viene sostituita da quella giapponese. Tenendo premuta una vocale escono le lettere accentate. La rotellina a destra apre le impostazioni: scrittura e skin (SugoiLight, SugoiDark o automatica).

Altro:

- **Scrivere trascinando il dito** sulle lettere, senza staccarlo: compare una scia rosa e alla fine la parola. Se non è quella giusta, nella barra ci sono le alternative, e il tasto cancella subito dopo la toglie tutta. Per le doppie basta fermare il dito un attimo sulla lettera.
- **Kaomoji** col tasto (^ω^): amore, triste, arrabbiato, kawaii e animali.
- **Frasi intere**: le frasi di tutti i giorni si traducono tutte insieme, non parola per parola.
- Anche qualche parola weeb (•ω•)
- **Spazio trascinato** a destra o sinistra per spostare il cursore.
- Su iOS 26 e successivi la barra è in liquid glass.

## Privacy

- La tastiera non chiede l'accesso completo (`RequestsOpenAccess` è `false`), quindi iOS non le dà internet né spazi condivisi con altre app.
- Il dizionario è dentro l'app: le parole si cercano solo sul telefono.
- Nessun dato raccolto, nessun tracciamento, nessun account. Salva solo la scrittura e la skin scelte.

## Installazione

Ogni push su `main` compila un `.ipa` senza firma con GitHub Actions (vedi `.github/workflows/compila.yml`), che si scarica dalle [Releases](../../releases). Si installa con [SideStore](https://sidestore.io) e un Apple ID gratuito; SideStore la firma sul telefono e la rinnova ogni 7 giorni.

Poi: Impostazioni → SugoiKeys → Tastiere → accendi SugoiKeys.

## Compilare

Serve un Mac con Xcode e [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
xcodegen generate
open SugoiKeys.xcodeproj
```

## Test

La logica della tastiera (`Core/`: dizionario, scorrimento, tasti, kaomoji, regole del testo) non dipende da UIKit e si prova anche su Linux:

```sh
swift test -c release -Xswiftc -enable-testing
```

## Dizionario

I file in `Dati/` sono generati da `script/costruisci_dizionario.py`:

- `dizionario.tsv` e `forme.tsv` dalle estrazioni di Wiktionary di [kaikki.org](https://kaikki.org): le tabelle di traduzione del Wiktionary inglese danno le coppie italiano–giapponese, il Wiktionary italiano le forme flesse (gatti → gatto);
- `script/aggiunte.tsv`, scritto a mano: frasi intere, parole in più e correzioni alle parole più comuni. Le sue traduzioni prendono il posto di quelle del Wiktionary;
- `parole.tsv`, le parole per lo scorrimento con quanto sono comuni, dalla lista italiana di [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (sottotitoli di OpenSubtitles).

```sh
python3 script/costruisci_dizionario.py kaikki.org-dictionary-English.jsonl.gz kaikki.org-dictionary-Italiano.jsonl it_50k.txt Dati
```

## Licenza

Il codice è sotto licenza MIT (`LICENSE`). I dati in `Dati/` vengono da Wiktionary e da FrequencyWords e sono sotto licenza [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
