#!/usr/bin/env python3
"""Costruisce il dizionario italiano → giapponese della tastiera.

Fonti (estratte da Wiktionary da kaikki.org, licenza CC BY-SA):
  - inglese.jsonl.gz: il Wiktionary inglese. Le tabelle di traduzione di ogni
    parola inglese hanno sia l'italiano sia il giapponese (kanji, kana, romaji).
    Le parole italiane e giapponesi nello stesso significato diventano coppie.
  - italiano.jsonl: il Wiktionary italiano, per le forme flesse
    (gatti → gatto, belle → bello).
  - it_50k.txt: le 50.000 parole italiane più usate nei sottotitoli, da
    FrequencyWords di Hermit Dave (OpenSubtitles, licenza CC BY-SA 4.0).

Più script/aggiunte.tsv, scritto a mano: frasi intere ("come va"), parole in più e le
correzioni alle parole comuni. Le sue traduzioni vengono prima delle altre.

Uscita, in Dati/:
  - dizionario.tsv: italiano, scrittura, kana, romaji (al massimo 4 per parola).
    Una riga con la sola parola italiana: c'è, ma non si traduce (gli articoli)
  - forme.tsv: forma, lemma
  - parole.tsv: parola, lettere senza accenti né doppie, frequenza (per lo scorrimento)

Uso: python3 -I script/costruisci_dizionario.py inglese.jsonl.gz italiano.jsonl it_50k.txt Dati/
"""

import collections
import gzip
import json
import math
import os
import re
import sys
import unicodedata

MASSIMO_PER_PAROLA = 4
# Forme cortesi o onorifiche: valgono, ma dopo quelle normali
TAG_CORTESI = {"honorific", "humble", "polite", "formal", "respectful"}
TAG_DA_SALTARE = {"archaic", "obsolete", "dated", "rare", "vulgar", "slang", "derogatory", "historical"}

ITALIANO = re.compile(r"^[a-zàèéìíîòóùú']+$")
PAROLA_SEMPLICE = re.compile(r"^[a-zàèéìíòóùú]+$")
KANA = re.compile(r"^[\u3040-\u30ffー・]+$")
HIRAGANA = re.compile(r"^[\u3040-\u309fー]+$")
GIAPPONESE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff]")
LATINO = re.compile(r"^[a-zA-Zāīūēōâîûêô' -]+$")


# --- kana → romaji (Hepburn), per le parole senza romaji nei dati ----------

SILLABE = {
    "きゃ": "kya", "きゅ": "kyu", "きょ": "kyo", "しゃ": "sha", "しゅ": "shu", "しょ": "sho",
    "ちゃ": "cha", "ちゅ": "chu", "ちょ": "cho", "にゃ": "nya", "にゅ": "nyu", "にょ": "nyo",
    "ひゃ": "hya", "ひゅ": "hyu", "ひょ": "hyo", "みゃ": "mya", "みゅ": "myu", "みょ": "myo",
    "りゃ": "rya", "りゅ": "ryu", "りょ": "ryo", "ぎゃ": "gya", "ぎゅ": "gyu", "ぎょ": "gyo",
    "じゃ": "ja", "じゅ": "ju", "じょ": "jo", "びゃ": "bya", "びゅ": "byu", "びょ": "byo",
    "ぴゃ": "pya", "ぴゅ": "pyu", "ぴょ": "pyo", "ふぁ": "fa", "ふぃ": "fi", "ふぇ": "fe",
    "ふぉ": "fo", "てぃ": "ti", "でぃ": "di", "うぃ": "wi", "うぇ": "we", "うぉ": "wo",
    "しぇ": "she", "じぇ": "je", "ちぇ": "che", "ゔぁ": "va", "ゔぃ": "vi", "ゔぇ": "ve", "ゔぉ": "vo",
}
SINGOLE = dict(zip(
    "あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをん"
    "がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔぁぃぅぇぉゃゅょゎ",
    "a i u e o ka ki ku ke ko sa shi su se so ta chi tsu te to na ni nu ne no ha hi fu he ho "
    "ma mi mu me mo ya yu yo ra ri ru re ro wa o n ga gi gu ge go za ji zu ze zo da ji zu de do "
    "ba bi bu be bo pa pi pu pe po vu a i u e o ya yu yo wa".split(),
))


def katakana_in_hiragana(testo):
    return "".join(chr(ord(c) - 0x60) if "ァ" <= c <= "ヶ" else c for c in testo)


def romaji_da_kana(kana):
    testo = katakana_in_hiragana(kana)
    uscita, i, raddoppia = [], 0, False
    while i < len(testo):
        coppia, c = testo[i:i + 2], testo[i]
        if c == "っ":
            raddoppia, i = True, i + 1
            continue
        if coppia in SILLABE:
            sillaba, i = SILLABE[coppia], i + 2
        elif c in SINGOLE:
            sillaba, i = SINGOLE[c], i + 1
        elif c == "ー" and uscita:
            sillaba, i = uscita[-1][-1], i + 1
        else:
            sillaba, i = "", i + 1
        if raddoppia and sillaba:
            sillaba = ("t" if sillaba.startswith("ch") else sillaba[0]) + sillaba
            raddoppia = False
        # ん prima di una vocale o di una y si scrive n' (kon'ya, non konya)
        if uscita and uscita[-1] == "n" and c != "ん" and sillaba[:1] in tuple("aiueoy"):
            uscita[-1] = "n'"
        uscita.append(sillaba)
    return "".join(uscita)


# --- romaji → hiragana, per le parole che nei dati hanno solo il romaji ------

ROMAJI_IN_KANA = {v: k for k, v in SINGOLE.items() if k not in "ぁぃぅぇぉゃゅょゎをぢづゔ"}
ROMAJI_IN_KANA.update({v: k for k, v in SILLABE.items()})
ROMAJI_IN_KANA.update({"o": "お", "ji": "じ", "zu": "ず", "wo": "を", "si": "し", "ti": "ち", "tu": "つ", "hu": "ふ"})
VOCALI_LUNGHE = {"ā": "aa", "ī": "ii", "ū": "uu", "ē": "ei", "ō": "ou", "â": "aa", "î": "ii", "û": "uu", "ê": "ei", "ô": "ou"}


# Particelle: in romaji si scrivono come si leggono, in kana no (konnichi wa → こんにちは)
PARTICELLE = {"wa": "は", "e": "へ", "o": "を", "wo": "を"}


def kana_da_romaji(romaji):
    pezzi = romaji.lower().split()
    if len(pezzi) > 1:
        kana = [PARTICELLE.get(p) if n and p in PARTICELLE else kana_da_romaji(p) for n, p in enumerate(pezzi)]
        return None if None in kana else "".join(kana)
    testo = "".join(VOCALI_LUNGHE.get(c, c) for c in romaji.lower()).replace("-", "")
    uscita, i = [], 0
    while i < len(testo):
        c = testo[i]
        if c == "'":
            i += 1
            continue
        # consonante doppia (kitte, matcha) → っ
        if i + 1 < len(testo) and c == testo[i + 1] and c not in "aiueon" or testo[i:i + 3] == "tch":
            uscita.append("っ")
            i += 1
            continue
        for lunghezza in (3, 2, 1):
            pezzo = testo[i:i + lunghezza]
            if pezzo in ROMAJI_IN_KANA:
                # "n" da sola vale ん solo se dopo non c'è una vocale o una y
                if pezzo == "n" and i + 1 < len(testo) and testo[i + 1] in "aiueoy":
                    continue
                uscita.append(ROMAJI_IN_KANA[pezzo])
                i += lunghezza
                break
        else:
            return None
    return "".join(uscita)




# --- lettura dei dati --------------------------------------------------------

def leggi_giapponese(t):
    """Restituisce (scrittura, kana, romaji) o None."""
    parola = (t.get("word") or "").strip()
    if not parola or not GIAPPONESE.search(parola) or " " in parola:
        return None
    pezzi = [p.strip() for p in (t.get("alt") or "").split(",") if p.strip()]
    kana = next((p for p in pezzi if KANA.match(p)), None)
    romaji = (t.get("roman") or "").strip() or next((p for p in pezzi if LATINO.match(p)), "")
    if KANA.match(parola):
        kana = parola
    if not kana and romaji:
        kana = kana_da_romaji(romaji)
    if not kana:
        return None
    romaji = senza_accenti_di_tono(romaji.lower().replace("’", "'")) if romaji else romaji_da_kana(kana)
    return parola, kana, romaji


def senza_accenti_di_tono(romaji):
    """Il Wiktionary segna a volte l'accento di tono (súde, sokó): nel romaji non serve.
    Le lineette sopra le vocali lunghe (ō, ū) restano."""
    staccato = unicodedata.normalize("NFD", romaji)
    return unicodedata.normalize("NFC", "".join(c for c in staccato if c not in "\u0300\u0301"))


def coppie_dal_wiktionary_inglese(percorso):
    """Per ogni significato inglese, accoppia le parole italiane e giapponesi."""
    coppie = collections.defaultdict(collections.Counter)   # italiano → {giapponese: punti}
    quante_volte = collections.Counter()                      # quanto è comune ogni parola giapponese
    with gzip.open(percorso, "rt", encoding="utf-8") as f:
        for riga in f:
            if '"lang_code": "ja"' not in riga or '"lang_code": "it"' not in riga:
                continue
            voce = json.loads(riga)
            gruppi = collections.defaultdict(lambda: ([], []))
            ordine = []
            # Le traduzioni stanno nella voce o, per le parole grandi, dentro ogni significato
            tutte = [(t.get("sense", ""), t) for t in voce.get("translations", [])]
            for n, significato in enumerate(voce.get("senses", [])):
                tutte += [(f"#{n}", t) for t in significato.get("translations", [])]
            for senso, t in tutte:
                if set(t.get("tags", [])) & TAG_DA_SALTARE:
                    continue
                if senso not in gruppi:
                    ordine.append(senso)
                if t.get("lang_code") == "it":
                    parola = (t.get("word") or "").strip().lower()
                    if ITALIANO.match(parola):
                        gruppi[senso][0].append(parola)
                elif t.get("lang_code") == "ja":
                    g = leggi_giapponese(t)
                    if g:
                        cortese = bool(set(t.get("tags", [])) & TAG_CORTESI)
                        gruppi[senso][1].append((g, cortese))
            for posizione, senso in enumerate(ordine):
                italiane, giapponesi = gruppi[senso]
                for g, _ in giapponesi:
                    quante_volte[g] += 1
                for i, it in enumerate(italiane):
                    for j, (g, cortese) in enumerate(giapponesi):
                        # Primo significato e prime parole della tabella valgono di più
                        punti = 10 / (1 + posizione) + 3 / (1 + i) + 1 / (1 + j)
                        coppie[it][g] += punti * (0.2 if cortese else 1)
    return coppie, quante_volte


def forme_dal_wiktionary_italiano(percorso, lemmi):
    forme = {}
    with open(percorso, encoding="utf-8") as f:
        for riga in f:
            if "form_of" not in riga:
                continue
            voce = json.loads(riga)
            forma = voce.get("word", "").lower()
            if not ITALIANO.match(forma) or forma in lemmi or forma in forme:
                continue
            for senso in voce.get("senses", []):
                for rif in senso.get("form_of", []):
                    lemma = (rif.get("word") or "").lower()
                    if lemma in lemmi:
                        forme[forma] = lemma
                        break
                if forma in forme:
                    break
    return forme


# Parole antiche o volgari che il Wiktionary non segna come tali
SCARTA = {"猫ま", "イく", "射精する"}


def leggi_aggiunte(percorso):
    """aggiunte.tsv: traduzioni scritte a mano, che vengono prima di quelle del Wiktionary.
    Una riga con la sola parola italiana: la parola c'è, ma in giapponese non si traduce (gli articoli)."""
    aggiunte = collections.defaultdict(list)
    with open(percorso, encoding="utf-8") as f:
        for riga in f:
            riga = riga.rstrip("\n")
            if not riga or riga.startswith("#"):
                continue
            campi = riga.split("\t")
            aggiunte[campi[0]]
            if len(campi) == 4:
                aggiunte[campi[0]].append(tuple(campi[1:]))
    return aggiunte


def piega(parola):
    """Toglie gli accenti: perché → perche"""
    return "".join(c for c in unicodedata.normalize("NFD", parola) if not unicodedata.combining(c))


def compatta(lettere):
    """Le doppie contano una volta sola: col dito "bello" e "belo" fanno la stessa strada"""
    return "".join(c for i, c in enumerate(lettere) if i == 0 or c != lettere[i - 1])


def parole_per_scorrimento(percorso_frequenze, lemmi):
    """Le parole che si possono scrivere trascinando il dito, con quanto sono comuni (log10)."""
    frequenze = {}
    with open(percorso_frequenze, encoding="utf-8") as f:
        for riga in f:
            parola, volte = riga.split()
            # "aaaah", "nooo": le lettere ripetute tre volte sono urla, non parole
            if PAROLA_SEMPLICE.match(parola) and int(volte) >= 20 and not re.search(r"(.)\1\1", parola):
                frequenze[parola] = math.log10(int(volte))
    parole = {p for p in frequenze if len(p) >= 2} | {p for p in lemmi if PAROLA_SEMPLICE.match(p) and len(p) >= 2}
    # "perche" e "perché": quella senza accento resta solo se è una parola vera del dizionario
    accentate = {piega(p) for p in parole if piega(p) != p}
    righe = []
    for p in sorted(parole):
        if p == piega(p) and p in accentate and p not in lemmi:
            continue
        lettere = compatta(piega(p))
        if len(lettere) >= 2:
            righe.append(f"{p}\t{lettere}\t{frequenze.get(p, 0.5):.2f}")
    return righe


def main():
    inglese, italiano, frequenze, cartella = sys.argv[1:5]
    coppie, quante_volte = coppie_dal_wiktionary_inglese(inglese)
    aggiunte = leggi_aggiunte(os.path.join(os.path.dirname(os.path.abspath(__file__)), "aggiunte.tsv"))

    righe = []
    for it in sorted(set(coppie) | set(aggiunte)):
        if it in aggiunte and not aggiunte[it]:
            righe.append(it)
            continue
        punti = coppie.get(it, {})
        # Le parole scritte a mano usano solo le loro traduzioni; le altre prima le parole giapponesi
        # più comuni in tutto il Wiktionary, poi le più vicine al significato
        if it in aggiunte:
            migliori = aggiunte[it]
        else:
            migliori = sorted(punti, key=lambda g: -(quante_volte[g] + punti[g] - len(g[1]) * 0.5))
        visti = set()
        for scrittura, kana, romaji in migliori:
            if scrittura in visti or scrittura in SCARTA:
                continue
            visti.add(scrittura)
            righe.append(f"{it}\t{scrittura}\t{kana}\t{romaji}")
            if len(visti) == MASSIMO_PER_PAROLA:
                break

    with open(f"{cartella}/dizionario.tsv", "w", encoding="utf-8") as f:
        f.write("\n".join(righe) + "\n")

    forme = forme_dal_wiktionary_italiano(italiano, set(coppie))
    with open(f"{cartella}/forme.tsv", "w", encoding="utf-8") as f:
        f.write("\n".join(f"{a}\t{b}" for a, b in sorted(forme.items())) + "\n")

    scorrimento = parole_per_scorrimento(frequenze, set(coppie) | {a for a in aggiunte if PAROLA_SEMPLICE.match(a)})
    with open(f"{cartella}/parole.tsv", "w", encoding="utf-8") as f:
        f.write("\n".join(scorrimento) + "\n")

    print(f"{len(coppie)} parole italiane, {len(aggiunte)} aggiunte a mano, {len(righe)} traduzioni, {len(forme)} forme, {len(scorrimento)} parole per lo scorrimento")


if __name__ == "__main__":
    main()
