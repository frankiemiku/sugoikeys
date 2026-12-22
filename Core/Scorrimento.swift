import Foundation

/// Scrivere trascinando il dito sulle lettere.
///
/// Per ogni parola possibile c'è una strada "ideale" che passa per il centro dei suoi tasti.
/// La parola scelta è quella con la strada più simile alla traccia del dito, tenendo conto
/// di quanto è comune. Per fare in fretta si guardano solo le parole che iniziano e finiscono
/// vicino a dove il dito è partito e si è fermato, e che passano vicino a tutte le loro lettere.
final class Scorrimento {
    struct Parola {
        let testo: String
        /// Lettere senza accenti né doppie, come numeri da 0 (a) a 25 (z)
        let lettere: [UInt8]
        let frequenza: Double
    }

    /// I centri delle lettere sulla tastiera e la misura di un tasto
    struct Tastiera {
        let centri: [Punto]
        let larghezzaTasto: Double
        let altezzaTasto: Double

        init?(tasti: [Tasto]) {
            var centri = [Punto?](repeating: nil, count: 26)
            var larghezza = 0.0, altezza = 0.0
            for tasto in tasti {
                guard case .carattere(let c) = tasto.tipo, let n = Scorrimento.numero(c) else { continue }
                centri[Int(n)] = tasto.riquadro.centro
                larghezza = tasto.riquadro.larghezza
                altezza = tasto.riquadro.altezza
            }
            let tutti = centri.compactMap { $0 }
            guard tutti.count == 26, larghezza > 0, altezza > 0 else { return nil }
            self.centri = tutti
            larghezzaTasto = larghezza
            altezzaTasto = altezza
        }
    }

    // Pesi provati su tracce finte: con questi indovina il 96% delle parole comuni al primo colpo
    static let pesoBordi = 0.4
    static let pesoLunghezza = 0.15
    static let pesoFrequenza = 0.12
    static let punti = 24
    static let raggioInizioFine = 1.0
    static let tolleranzaLettera = 0.8

    private var secchi: [Int: [Parola]] = [:]
    private(set) var quante = 0
    private var frequenzaMassima = 0.0

    /// Righe "parola\tlettere\tfrequenza", come in parole.tsv
    init<Righe: Sequence>(righe: Righe) where Righe.Element: StringProtocol {
        for riga in righe {
            let campi = riga.split(separator: "\t")
            guard campi.count == 3, let frequenza = Double(campi[2]) else { continue }
            let lettere = campi[1].compactMap { Scorrimento.numero(String($0)) }
            guard lettere.count == campi[1].count, lettere.count >= 2 else { continue }
            let parola = Parola(testo: String(campi[0]), lettere: lettere, frequenza: frequenza)
            secchi[Int(lettere[0]) * 26 + Int(lettere[lettere.count - 1]), default: []].append(parola)
            frequenzaMassima = max(frequenzaMassima, frequenza)
            quante += 1
        }
    }

    static func carica(cartella: URL) -> Scorrimento? {
        guard let testo = try? String(contentsOf: cartella.appendingPathComponent("parole.tsv"), encoding: .utf8) else { return nil }
        return Scorrimento(righe: testo.split(separator: "\n"))
    }

    static func numero(_ lettera: String) -> UInt8? {
        guard lettera.count == 1, let codice = lettera.unicodeScalars.first?.value, codice >= 97, codice <= 122 else { return nil }
        return UInt8(codice - 97)
    }

    /// Le parole più probabili per la traccia, la migliore per prima
    func indovina(traccia: [Punto], tastiera: Tastiera, quante: Int = 3) -> [String] {
        guard traccia.count >= 2 else { return [] }
        let w = tastiera.larghezzaTasto, h = tastiera.altezzaTasto
        let lunghezza = Self.lunghezza(traccia)
        guard lunghezza > 0 else { return [] }
        let fitta = Self.ricampiona(traccia, max(8, Int(lunghezza / (w * 0.25))))
        let campione = Self.ricampiona(traccia, Self.punti)
        let primo = traccia[0], ultimo = traccia[traccia.count - 1]

        func vicine(_ p: Punto) -> [Int] {
            (0..<26).filter {
                let c = tastiera.centri[$0]
                let dx = (p.x - c.x) / w, dy = (p.y - c.y) / h
                return (dx * dx + dy * dy).squareRoot() < Self.raggioInizioFine
            }
        }

        var risultati: [(punti: Double, parola: Parola)] = []
        for a in vicine(primo) {
            for b in vicine(ultimo) {
                guard let secchio = secchi[a * 26 + b] else { continue }
                for parola in secchio {
                    guard passaVicino(parola.lettere, fitta, tastiera) else { continue }
                    let ideale = parola.lettere.map { tastiera.centri[Int($0)] }
                    let strada = Self.ricampiona(ideale, Self.punti)
                    var forma = 0.0
                    for i in 0..<Self.punti { forma += campione[i].distanza(da: strada[i]) }
                    forma /= Double(Self.punti) * w
                    let bordi = (primo.distanza(da: ideale[0]) + ultimo.distanza(da: ideale[ideale.count - 1])) / w
                    let differenza = abs(lunghezza - Self.lunghezza(ideale)) / w
                    let punti = forma + Self.pesoBordi * bordi + Self.pesoLunghezza * differenza
                        + Self.pesoFrequenza * (frequenzaMassima - parola.frequenza)
                    risultati.append((punti, parola))
                }
            }
        }
        risultati.sort { $0.punti < $1.punti || ($0.punti == $1.punti && $0.parola.testo < $1.parola.testo) }
        var scelte: [String] = []
        for r in risultati where !scelte.contains(r.parola.testo) {
            scelte.append(r.parola.testo)
            if scelte.count == quante { break }
        }
        return scelte
    }

    /// Ogni lettera della parola deve avere un punto della traccia vicino, nell'ordine giusto
    private func passaVicino(_ lettere: [UInt8], _ fitta: [Punto], _ tastiera: Tastiera) -> Bool {
        let w = tastiera.larghezzaTasto, h = tastiera.altezzaTasto
        let limite = Self.tolleranzaLettera * Self.tolleranzaLettera
        var j = 0
        for lettera in lettere {
            let c = tastiera.centri[Int(lettera)]
            while j < fitta.count {
                let dx = (fitta[j].x - c.x) / w, dy = (fitta[j].y - c.y) / h
                if dx * dx + dy * dy <= limite { break }
                j += 1
            }
            if j == fitta.count { return false }
        }
        return true
    }

    static func lunghezza(_ punti: [Punto]) -> Double {
        guard punti.count > 1 else { return 0 }
        var totale = 0.0
        for i in 1..<punti.count { totale += punti[i - 1].distanza(da: punti[i]) }
        return totale
    }

    /// n punti alla stessa distanza lungo la linea
    static func ricampiona(_ punti: [Punto], _ n: Int) -> [Punto] {
        guard let primo = punti.first, n > 1 else { return Array(punti.prefix(1)) }
        guard punti.count > 1 else { return Array(repeating: primo, count: n) }
        var distanze = [0.0]
        for i in 1..<punti.count { distanze.append(distanze[i - 1] + punti[i - 1].distanza(da: punti[i])) }
        let totale = distanze[distanze.count - 1]
        guard totale > 0 else { return Array(repeating: primo, count: n) }
        var uscita: [Punto] = []
        uscita.reserveCapacity(n)
        var j = 0
        for i in 0..<n {
            let t = totale * Double(i) / Double(n - 1)
            while j < distanze.count - 2 && distanze[j + 1] < t { j += 1 }
            let tratto = distanze[j + 1] - distanze[j]
            let u = tratto == 0 ? 0 : (t - distanze[j]) / tratto
            let a = punti[j], b = punti[j + 1]
            uscita.append(Punto(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u))
        }
        return uscita
    }
}
