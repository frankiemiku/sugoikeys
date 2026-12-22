# SugoiKeys

Tastiera per iPhone che mentre scrivi in italiano mostra la parola in giapponese nella barra dei suggerimenti. Scrivi "gatto" e compare 猫.

Il pallino rosa a sinistra della barra cambia scrittura:

| Pallino | Scrittura | gatto |
|---|---|---|
| ro | romaji | neko |
| か | hiragana e katakana | ねこ |
| 漢 | kanji e kana | 猫 ねこ |

Toccando un suggerimento, la parola italiana viene sostituita da quella giapponese. Tenendo premuta una vocale escono le lettere accentate. La rotellina a destra apre le impostazioni: scrittura e skin (SugoiLight, SugoiDark o automatica).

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

## Dizionario

`Dati/dizionario.tsv` e `Dati/forme.tsv` sono generati da `script/costruisci_dizionario.py` a partire dalle estrazioni di Wiktionary di [kaikki.org](https://kaikki.org): le tabelle di traduzione del Wiktionary inglese danno le coppie italiano–giapponese, il Wiktionary italiano le forme flesse (gatti → gatto).

```sh
python3 script/costruisci_dizionario.py kaikki.org-dictionary-English.jsonl.gz kaikki.org-dictionary-Italiano.jsonl Dati
```

## Licenza

Il codice è sotto licenza MIT (`LICENSE`). I dati in `Dati/` vengono da Wiktionary e sono sotto licenza [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
