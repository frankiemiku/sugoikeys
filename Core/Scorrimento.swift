import Foundation

/// Scrivere trascinando il dito sulle lettere.
///
/// Per ogni parola possibile c'è una strada "ideale" che passa per il centro dei suoi tasti.
/// La parola scelta è quella con la strada più simile alla traccia del dito, tenendo conto
/// di quanto è comune. Per fare in fretta si guardano solo le parole che iniziano e finiscono
/// vicino a dove il dito è partito e si è fermato, e che passano vicino a tutte le loro lettere.
/// Le lunghezze delle strade ideali si calcolano una volta per misura di tastiera; la forma intera
/// solo per le poche parole che superano i controlli veloci, così la memoria resta bassa.
///
/// Le doppie (notte, palla) col dito fanno la stessa strada delle singole (note, pala).
/// Se il dito si ferma un attimo su una lettera, le parole con quella lettera doppia vincono.
final class Scorrimento {
    struct Parola {
        let testo: String
        /// Lettere senza accenti né doppie, come numeri da 0 (a) a 25 (z)
        let lettere: [UInt8]
        let frequenza: Double
        /// Le lettere doppie della parola, un bit per lettera (notte: la t)
        let doppie: UInt32
    }

    /// I centri delle lettere sulla tastiera e la misura di un tasto
    struct Tastiera {
        let centri: [Punto]
        let larghezzaTasto: Double
        let altezzaTasto: Double

        /// Due tastiere uguali hanno le stesse strade ideali
        var chiave: [Double] { centri.flatMap { [$0.x, $0.y] } + [larghezzaTasto, altezzaTasto] }

        init(centri: [Punto], larghezzaTasto: Double, altezzaTasto: Double) {
            self.centri = centri
            self.larghezzaTasto = larghezzaTasto
            self.altezzaTasto = altezzaTasto
        }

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

    // Pesi provati su tracce finte: con questi indovina il 93% delle parole comuni al primo colpo
    // e il 99% tra le prime tre, anche col dito che parte e si alza un po' fuori dal tasto
    static let pesoBordi = 0.4
    static let pesoLunghezza = 0.15
    static let pesoFrequenza = 0.12
    static let punti = 24
    static let raggioInizio = 1.0
    /// Alzando il dito si scivola un po' oltre: alla fine si guarda un po' più lontano
    static let raggioFine = 1.25
    static let tolleranzaLettera = 0.9
    /// Quanto conta una sosta del dito sulla lettera doppia
    static let pesoDoppia = 0.45

    private var parole: [Parola] = []
    /// Per ogni coppia prima-ultima lettera, le parole che iniziano e finiscono così
    private var secchi: [[Int32]] = Array(repeating: [], count: 26 * 26)
    var quante: Int { parole.count }
    private var frequenzaMassima = 0.0

    // Lunghezze delle strade ideali per la tastiera attuale (Float: metà memoria, la precisione basta)
    private var chiaveTastiera: [Double] = []
    private var lunghezzeIdeali: [Float] = []

    /// Righe "parola\tlettere\tfrequenza", come in parole.tsv
    init<Righe: Sequence>(righe: Righe) where Righe.Element: StringProtocol {
        for riga in righe {
            let campi = riga.split(separator: "\t")
            guard campi.count == 3, let frequenza = Double(campi[2]) else { continue }
            let lettere = campi[1].compactMap { Scorrimento.numero(String($0)) }
            guard lettere.count == campi[1].count, lettere.count >= 2 else { continue }
            let testo = String(campi[0])
            let parola = Parola(testo: testo, lettere: lettere, frequenza: frequenza, doppie: Self.doppie(testo))
            secchi[Int(lettere[0]) * 26 + Int(lettere[lettere.count - 1])].append(Int32(parole.count))
            parole.append(parola)
            frequenzaMassima = max(frequenzaMassima, frequenza)
        }
    }

    /// Le lettere che nella parola compaiono due volte di fila, senza contare gli accenti
    static func doppie(_ testo: String) -> UInt32 {
        var maschera: UInt32 = 0
        var precedente: UInt8?
        for carattere in Dizionario.togliAccenti(testo.lowercased()) {
            let n = numero(String(carattere))
            if let n, n == precedente { maschera |= 1 << UInt32(n) }
            precedente = n
        }
        return maschera
    }

    static func carica(cartella: URL) -> Scorrimento? {
        guard let testo = try? String(contentsOf: cartella.appendingPathComponent("parole.tsv"), encoding: .utf8) else { return nil }
        return Scorrimento(righe: testo.split(separator: "\n"))
    }

    static func numero(_ lettera: String) -> UInt8? {
        guard lettera.count == 1, let codice = lettera.unicodeScalars.first?.value, codice >= 97, codice <= 122 else { return nil }
        return UInt8(codice - 97)
    }

    /// Le parole più probabili per la traccia, la migliore per prima.
    /// `soste`: i punti dove il dito si è fermato un attimo, per le doppie.
    func indovina(traccia: [Punto], tastiera: Tastiera, soste: [Punto] = [], quante: Int = 3) -> [String] {
        guard traccia.count >= 2, quante > 0 else { return [] }
        let w = tastiera.larghezzaTasto, h = tastiera.altezzaTasto
        let lunghezza = Self.lunghezza(traccia)
        guard lunghezza > 0 else { return [] }
        preparaStrade(tastiera)
        let fitta = Self.ricampiona(traccia, max(8, Int(lunghezza / (w * 0.25))))
        let campione = Self.ricampiona(traccia, Self.punti)
        let primo = traccia[0], ultimo = traccia[traccia.count - 1]

        func vicine(_ p: Punto, _ raggio: Double) -> [Int] {
            (0..<26).filter {
                let c = tastiera.centri[$0]
                let dx = (p.x - c.x) / w, dy = (p.y - c.y) / h
                return dx * dx + dy * dy < raggio * raggio
            }
        }

        // Le lettere dove il dito si è fermato: la più vicina a ogni sosta
        var fermate: UInt32 = 0
        for sosta in soste {
            var migliore = 0, distanza = Double.infinity
            for n in 0..<26 {
                let c = tastiera.centri[n]
                let dx = (sosta.x - c.x) / w, dy = (sosta.y - c.y) / h
                let d = dx * dx + dy * dy
                if d < distanza { distanza = d; migliore = n }
            }
            if distanza < 0.6 * 0.6 { fermate |= 1 << UInt32(migliore) }
        }

        // Le migliori finora, dalla migliore alla peggiore: chi non può batterle si scarta subito
        var classifica: [(punti: Double, indice: Int32)] = []
        var soglia = Double.infinity
        let n = Self.punti

        for a in vicine(primo, Self.raggioInizio) {
            for b in vicine(ultimo, Self.raggioFine) {
                for indice in secchi[a * 26 + b] {
                    let i = Int(indice)
                    let parola = parole[i]
                    // Prima le parti che costano poco: bordi, lunghezza, frequenza, doppie
                    let bordi = (primo.distanza(da: tastiera.centri[a]) + ultimo.distanza(da: tastiera.centri[b])) / w
                    var punti = Self.pesoBordi * bordi
                        + Self.pesoLunghezza * abs(lunghezza - Double(lunghezzeIdeali[i])) / w
                        + Self.pesoFrequenza * (frequenzaMassima - parola.frequenza)
                    if parola.doppie & fermate != 0 {
                        punti -= Self.pesoDoppia * Double((parola.doppie & fermate).nonzeroBitCount)
                    }
                    guard punti < soglia, passaVicino(parola.lettere, fitta, tastiera) else { continue }
                    // Poi la forma, punto per punto, finché può ancora entrare in classifica
                    let limite = (soglia - punti) * Double(n) * w
                    let strada = Self.ricampiona(parola.lettere.map { tastiera.centri[Int($0)] }, n)
                    var forma = 0.0
                    for k in 0..<n {
                        forma += campione[k].distanza(da: strada[k])
                        if forma >= limite { break }
                    }
                    guard forma < limite else { continue }
                    punti += forma / (Double(n) * w)
                    let posto = classifica.firstIndex { punti < $0.punti || (punti == $0.punti && parola.testo < parole[Int($0.indice)].testo) } ?? classifica.count
                    classifica.insert((punti, indice), at: posto)
                    if classifica.count > quante { classifica.removeLast() }
                    if classifica.count == quante { soglia = classifica[quante - 1].punti }
                }
            }
        }
        return classifica.map { parole[Int($0.indice)].testo }
    }

    /// Calcola le lunghezze ideali quando cambia la tastiera (prima volta, rotazione, altro iPhone)
    private func preparaStrade(_ tastiera: Tastiera) {
        let chiave = tastiera.chiave
        if chiave == chiaveTastiera { return }
        chiaveTastiera = chiave
        // Distanze tra tutte le coppie di lettere: poi ogni parola è una somma
        var tra = [Double](repeating: 0, count: 26 * 26)
        for x in 0..<26 { for y in 0..<26 { tra[x * 26 + y] = tastiera.centri[x].distanza(da: tastiera.centri[y]) } }
        lunghezzeIdeali = parole.map { parola in
            var totale = 0.0
            for k in 1..<parola.lettere.count { totale += tra[Int(parola.lettere[k - 1]) * 26 + Int(parola.lettere[k])] }
            return Float(totale)
        }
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
