import Foundation
@testable import SugoiCore

/// La cartella Dati del progetto, accanto a questa
let cartellaDati = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("Dati")

/// Caricati una volta sola per tutti i test
let dizionario = Dizionario.carica(cartella: cartellaDati)
let scorrimento = Scorrimento.carica(cartella: cartellaDati)!

/// Numeri casuali ripetibili: i test danno sempre lo stesso risultato
struct Casuale {
    private var stato: UInt64

    init(seme: UInt64) { stato = seme }

    mutating func prossimo() -> UInt64 {
        stato &+= 0x9E37_79B9_7F4A_7C15
        var z = stato
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func uniforme() -> Double {
        Double(prossimo() >> 11) / Double(1 << 53)
    }

    /// Distribuzione normale (Box-Muller)
    mutating func normale(_ sigma: Double) -> Double {
        let u = max(uniforme(), 1e-12), v = uniforme()
        return sigma * (-2 * log(u)).squareRoot() * cos(2 * .pi * v)
    }
}

/// La tastiera di un iPhone 11: larga 414 punti, 228 per i tasti
let tastiIPhone11 = Disposizione.tasti(livello: .lettere, larghezza: 414, altezza: 228, globo: false)
let tastieraIPhone11 = Scorrimento.Tastiera(tasti: tastiIPhone11)!

func centro(_ lettera: Character) -> Punto {
    tastieraIPhone11.centri[Int(Scorrimento.numero(String(lettera))!)]
}

/// La traccia di un dito che scrive la parola: passa vicino alle lettere, con un po' di imprecisione
func tracciaFinta(_ parola: String, rumore: Double, casuale: inout Casuale) -> [Punto] {
    let semplice = Dizionario.togliAccenti(parola)
    var lettere: [Character] = []
    for c in semplice where lettere.last != c { lettere.append(c) }
    let w = tastieraIPhone11.larghezzaTasto, h = tastieraIPhone11.altezzaTasto
    let punti = lettere.map { c -> Punto in
        let p = centro(c)
        return Punto(x: p.x + casuale.normale(rumore * w), y: p.y + casuale.normale(rumore * h))
    }
    let quanti = max(10, Int(Scorrimento.lunghezza(punti) / 4))
    let fitta = Scorrimento.ricampiona(punti, quanti)
    // Il dito taglia gli angoli: media mobile
    var liscia: [Punto] = []
    for i in fitta.indices {
        let intorno = fitta[max(0, i - 2)...min(fitta.count - 1, i + 2)]
        liscia.append(Punto(x: intorno.map(\.x).reduce(0, +) / Double(intorno.count),
                            y: intorno.map(\.y).reduce(0, +) / Double(intorno.count)))
    }
    liscia[0] = fitta[0]
    liscia[liscia.count - 1] = fitta[fitta.count - 1]
    return liscia
}

/// Parole di tutti i giorni
let paroleComuni = """
ciao gatto casa grazie buongiorno sono bello bella amore scuola acqua libro mangiare cane mamma papà \
amico amica oggi domani sera notte giorno tempo lavoro città strada mare sole luna cielo fiore rosso \
verde bianco nero grande piccolo nuovo vecchio buono cattivo felice triste stanco caffè pizza pane \
latte vino birra treno macchina telefono computer musica film gioco giocare studiare scrivere leggere \
parlare dormire andare venire fare dire vedere sapere volere potere dovere perché quando dove come \
cosa chi tutto niente sempre mai ancora già molto poco troppo bene male prego scusa forse insieme \
famiglia fratello sorella figlio figlia nonna nonno ragazzo ragazza donna uomo bambino tavolo sedia \
finestra porta camera cucina bagno letto giapponese italiano inglese università esame che non della
""".split(separator: " ").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
