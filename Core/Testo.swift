import Foundation

/// Regole sul testo scritto: quale parola tradurre, quando mettere la maiuscola, gli spazi.
enum Testo {
    /// L'ultima parola in lettere latine prima del cursore.
    /// Si ferma al giapponese e alle kaomoji: in "今日はciao" la parola è "ciao".
    static func ultimaParola(in testo: String) -> String {
        var parola = ""
        for carattere in testo.reversed() {
            guard latina(carattere) || carattere == "'" else { break }
            parola.insert(carattere, at: parola.startIndex)
        }
        // "l'acqua": la parola da tradurre è "acqua"
        if let apostrofo = parola.lastIndex(of: "'") {
            parola = String(parola[parola.index(after: apostrofo)...])
        }
        return parola
    }

    /// Le ultime parole prima del cursore, per riconoscere le frasi intere ("come va", "ti voglio bene").
    /// Dalla più lunga alla più corta, da 2 a `massimo` parole, staccate da uno spazio solo, come sono scritte.
    /// Una parola con l'apostrofo vale anche da sola ("d'accordo").
    static func frasi(in testo: String, massimo: Int = 5) -> [String] {
        var inizi: [String.Index] = []
        var fine = testo.endIndex
        while inizi.count < massimo {
            var inizio = fine
            while inizio > testo.startIndex {
                let prima = testo.index(before: inizio)
                let carattere = testo[prima]
                guard latina(carattere) || carattere == "'" || carattere == "’" else { break }
                inizio = prima
            }
            guard inizio < fine else { break }
            inizi.append(inizio)
            guard inizio > testo.startIndex, testo[testo.index(before: inizio)] == " " else { break }
            fine = testo.index(before: inizio)
        }
        var risultato = inizi.dropFirst().reversed().map { String(testo[$0...]) }
        if let ultima = inizi.first, testo[ultima...].contains(where: { $0 == "'" || $0 == "’" }) {
            risultato.append(String(testo[ultima...]))
        }
        return risultato
    }

    /// Lettere dell'alfabeto latino, accentate comprese (à, é, ñ…)
    static func latina(_ carattere: Character) -> Bool {
        guard carattere.unicodeScalars.count == 1, let codice = carattere.unicodeScalars.first?.value else { return false }
        return carattere.isLetter && codice < 0x250 && codice != 0xD7 && codice != 0xF7
    }

    /// La maiuscola dopo il testo: a inizio testo, dopo ". " "! " "? " e dopo un a capo
    static func maiuscole(dopo testo: String, attuale: Maiuscole) -> Maiuscole {
        if attuale == .blocco { return .blocco }
        let finale = testo.trimmingCharacters(in: .whitespaces).last
        let fineFrase = testo.hasSuffix(" ") && (finale == "." || finale == "!" || finale == "?")
        if testo.isEmpty || fineFrase || testo.hasSuffix("\n") { return .una }
        if attuale == .una, !ultimaParola(in: testo).isEmpty, !testo.hasSuffix(" ") { return .no }
        return attuale
    }

    /// Doppio spazio dopo una parola: diventa ". " come sulla tastiera di Apple.
    /// Solo dopo lettere latine o numeri: non dopo il giapponese né dopo una kaomoji come (•ω•)ノ
    static func doppioSpazioDiventaPunto(_ testo: String) -> Bool {
        guard testo.hasSuffix(" "), let precedente = testo.dropLast().last else { return false }
        return latina(precedente) || ("0"..."9").contains(precedente)
    }

    /// Prima di una parola scritta col dito serve uno spazio, se la parola precedente è attaccata
    static func serveSpazioPrima(_ testo: String) -> Bool {
        guard let ultimo = testo.last else { return false }
        return !(ultimo.isWhitespace || "'’([{«\"/-".contains(ultimo))
    }

    static func conMaiuscole(_ parola: String, _ maiuscole: Maiuscole) -> String {
        switch maiuscole {
        case .no: return parola
        case .blocco: return parola.uppercased()
        case .una: return parola.prefix(1).uppercased() + parola.dropFirst()
        }
    }

    /// Quanti caratteri cancella il tasto ⌫: tutta la kaomoji o la parola appena scritta col dito,
    /// se il testo finisce ancora con quella; altrimenti uno.
    static func daCancellare(testo: String, blocco: String?) -> Int {
        if let blocco, !blocco.isEmpty, testo.hasSuffix(blocco) { return blocco.count }
        return 1
    }
}
