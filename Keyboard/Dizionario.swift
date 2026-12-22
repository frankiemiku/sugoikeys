import Foundation

/// Una traduzione: la parola italiana e il giapponese in tre scritture.
struct Voce: Hashable {
    let italiano: String
    let scrittura: String
    let kana: String
    let romaji: String

    func testo(_ modalita: Modalita) -> String {
        switch modalita {
        case .romaji: return romaji
        case .kana: return kana
        case .kanji: return scrittura
        }
    }
}

/// Il dizionario sta tutto dentro la tastiera: nessuna richiesta a internet.
final class Dizionario {
    private var voci: [String: [Voce]] = [:]
    private var chiavi: [String] = []
    private var forme: [String: String] = [:]
    private var senzaAccenti: [String: String] = [:]

    /// Legge i file del dizionario. Va chiamato fuori dal thread principale.
    static func carica() -> Dizionario {
        let dizionario = Dizionario()
        let pacchetto = Bundle(for: Dizionario.self)

        if let url = pacchetto.url(forResource: "dizionario", withExtension: "tsv"),
           let testo = try? String(contentsOf: url, encoding: .utf8) {
            for riga in testo.split(separator: "\n") {
                let campi = riga.split(separator: "\t", omittingEmptySubsequences: false)
                guard campi.count == 4 else { continue }
                let voce = Voce(italiano: String(campi[0]), scrittura: String(campi[1]), kana: String(campi[2]), romaji: String(campi[3]))
                dizionario.voci[voce.italiano, default: []].append(voce)
            }
        }
        dizionario.chiavi = dizionario.voci.keys.sorted()
        for chiave in dizionario.chiavi {
            let semplice = Dizionario.togliAccenti(chiave)
            if semplice != chiave, dizionario.senzaAccenti[semplice] == nil {
                dizionario.senzaAccenti[semplice] = chiave
            }
        }

        if let url = pacchetto.url(forResource: "forme", withExtension: "tsv"),
           let testo = try? String(contentsOf: url, encoding: .utf8) {
            for riga in testo.split(separator: "\n") {
                let campi = riga.split(separator: "\t")
                guard campi.count == 2 else { continue }
                dizionario.forme[String(campi[0])] = String(campi[1])
            }
        }
        return dizionario
    }

    /// Traduzioni della parola scritta. Se non c'è, completa le parole che iniziano così.
    func cerca(_ parola: String, quante: Int = 3) -> (voci: [Voce], esatta: Bool) {
        let p = parola.lowercased()
        guard !p.isEmpty else { return ([], false) }

        for chiave in [p, forme[p], senzaAccenti[p], forme[Dizionario.togliAccenti(p)]].compactMap({ $0 }) {
            if let trovate = voci[chiave] {
                return (Array(trovate.prefix(quante)), true)
            }
        }

        guard p.count >= 2 else { return ([], false) }
        var trovate: [String] = []
        var i = primoIndice(maggioreOUgualeA: p)
        while i < chiavi.count, chiavi[i].hasPrefix(p), trovate.count < 40 {
            trovate.append(chiavi[i])
            i += 1
        }
        // Prima le parole più corte: di solito sono le più comuni
        let migliori = trovate.sorted { ($0.count, $0) < ($1.count, $1) }.prefix(quante)
        return (migliori.compactMap { voci[$0]?.first }, false)
    }

    private func primoIndice(maggioreOUgualeA p: String) -> Int {
        var basso = 0, alto = chiavi.count
        while basso < alto {
            let medio = (basso + alto) / 2
            if chiavi[medio] < p { basso = medio + 1 } else { alto = medio }
        }
        return basso
    }

    static func togliAccenti(_ testo: String) -> String {
        testo.folding(options: .diacriticInsensitive, locale: Locale(identifier: "it_IT"))
    }
}
