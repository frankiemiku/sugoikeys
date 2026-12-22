import Foundation

struct Punto: Equatable {
    var x: Double
    var y: Double

    func distanza(da altro: Punto) -> Double {
        ((x - altro.x) * (x - altro.x) + (y - altro.y) * (y - altro.y)).squareRoot()
    }
}

struct Riquadro: Equatable {
    var x: Double
    var y: Double
    var larghezza: Double
    var altezza: Double

    var centro: Punto { Punto(x: x + larghezza / 2, y: y + altezza / 2) }

    func contiene(_ p: Punto) -> Bool {
        p.x >= x && p.x < x + larghezza && p.y >= y && p.y < y + altezza
    }

    /// 0 se il punto è dentro, altrimenti quanto manca per arrivarci
    func distanza(da p: Punto) -> Double {
        let dx = max(x - p.x, 0, p.x - (x + larghezza))
        let dy = max(y - p.y, 0, p.y - (y + altezza))
        return (dx * dx + dy * dy).squareRoot()
    }
}

enum Livello: Equatable {
    case lettere, numeri, simboli
}

enum Maiuscole: Equatable {
    case no, una, blocco
}

enum TipoTasto: Equatable {
    case carattere(String)
    case maiuscole
    case cancella
    case livello(Livello)
    case globo
    case kaomoji
    case spazio
    case invio
}

struct Tasto: Equatable {
    let tipo: TipoTasto
    let riquadro: Riquadro
}

/// Dove sta ogni tasto. La usano sia il disegno sia il tocco, così combaciano sempre.
enum Disposizione {
    static let margine = 3.0
    static let sopra = 6.0

    static let lettere = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["z", "x", "c", "v", "b", "n", "m"],
    ]
    static let numeri = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "€", "&", "@", "\""],
        [".", ",", "?", "!", "'"],
    ]
    static let simboli = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "$", "£", "¥", "•"],
        [".", ",", "?", "!", "'"],
    ]
    /// Tieni premuta una vocale per le lettere accentate
    static let accenti: [String: [String]] = [
        "a": ["à", "á"], "e": ["è", "é"], "i": ["ì", "í"], "o": ["ò", "ó"], "u": ["ù", "ú"],
    ]

    static func righe(_ livello: Livello) -> [[String]] {
        switch livello {
        case .lettere: return lettere
        case .numeri: return numeri
        case .simboli: return simboli
        }
    }

    /// Larghezza di un tasto normale: un decimo della riga più lunga
    static func larghezzaTasto(_ larghezza: Double) -> Double {
        (larghezza - 2 * margine) / 10
    }

    static func altezzaRiga(_ altezza: Double) -> Double {
        (altezza - sopra) / 4
    }

    static func tasti(livello: Livello, larghezza: Double, altezza: Double, globo: Bool) -> [Tasto] {
        let w = larghezzaTasto(larghezza)
        let h = altezzaRiga(altezza)
        guard w > 0, h > 0 else { return [] }
        let righe = righe(livello)
        var tasti: [Tasto] = []

        func riga(_ caratteri: [String], y: Double, larghezzaTasto: Double) {
            var x = (larghezza - Double(caratteri.count) * larghezzaTasto) / 2
            for carattere in caratteri {
                tasti.append(Tasto(tipo: .carattere(carattere), riquadro: Riquadro(x: x, y: y, larghezza: larghezzaTasto, altezza: h)))
                x += larghezzaTasto
            }
        }

        riga(righe[0], y: sopra, larghezzaTasto: w)
        riga(righe[1], y: sopra + h, larghezzaTasto: w)

        let y3 = sopra + 2 * h
        let sinistra: TipoTasto = livello == .lettere ? .maiuscole : .livello(livello == .numeri ? .simboli : .numeri)
        tasti.append(Tasto(tipo: sinistra, riquadro: Riquadro(x: margine, y: y3, larghezza: 1.4 * w, altezza: h)))
        riga(righe[2], y: y3, larghezzaTasto: livello == .lettere ? w : 1.35 * w)
        tasti.append(Tasto(tipo: .cancella, riquadro: Riquadro(x: larghezza - margine - 1.4 * w, y: y3, larghezza: 1.4 * w, altezza: h)))

        let y4 = sopra + 3 * h
        var x = margine
        func aggiungi(_ tipo: TipoTasto, _ larghezzaTasto: Double) {
            tasti.append(Tasto(tipo: tipo, riquadro: Riquadro(x: x, y: y4, larghezza: larghezzaTasto, altezza: h)))
            x += larghezzaTasto
        }
        aggiungi(.livello(livello == .lettere ? .numeri : .lettere), 1.25 * w)
        if globo { aggiungi(.globo, 1.25 * w) }
        aggiungi(.kaomoji, 1.25 * w)
        let invio = 2.2 * w
        aggiungi(.spazio, larghezza - margine - invio - x)
        aggiungi(.invio, invio)
        return tasti
    }

    /// Il tasto sotto il dito. Negli spazi vuoti (ai lati della seconda riga, nei margini) vale il più vicino.
    static func indice(in tasti: [Tasto], a p: Punto) -> Int? {
        if let dentro = tasti.firstIndex(where: { $0.riquadro.contiene(p) }) { return dentro }
        var migliore: Int?
        var distanzaMigliore = Double.infinity
        for (i, tasto) in tasti.enumerated() {
            let d = tasto.riquadro.distanza(da: p)
            if d < distanzaMigliore {
                distanzaMigliore = d
                migliore = i
            }
        }
        return migliore
    }
}
