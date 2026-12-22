import SwiftUI
import UIKit

enum Livello {
    case lettere, numeri, simboli
}

enum Maiuscole {
    case no, una, blocco
}

/// Un suggerimento nella barra in alto.
struct Suggerimento: Identifiable {
    let id = UUID()
    let voce: Voce
    /// false se è il completamento di una parola non ancora finita
    let esatto: Bool
}

/// Tutto quello che la tastiera ricorda mentre scrivi.
/// Le preferenze stanno nelle UserDefaults della tastiera: non le vede nessun altro.
@MainActor
final class StatoTastiera: ObservableObject {
    @Published var livello: Livello = .lettere
    @Published var maiuscole: Maiuscole = .una
    @Published var parola = ""
    @Published var suggerimenti: [Suggerimento] = []
    @Published var accenti: [String] = []
    @Published var pannello = false
    @Published var mostraGlobo = true
    @Published var tastoInvio = "invio"

    @Published var modalita: Modalita {
        didSet { UserDefaults.standard.set(modalita.rawValue, forKey: "modalita") }
    }

    @Published var skin: Skin {
        didSet { UserDefaults.standard.set(skin.rawValue, forKey: "skin") }
    }

    var scrivi: (String) -> Void = { _ in }
    var cancella: (Int) -> Void = { _ in }
    var prossimaTastiera: () -> Void = {}

    private var dizionario: Dizionario?
    private var ultimoSpazio = Date.distantPast
    private var testoPrima = ""

    init() {
        modalita = Modalita(rawValue: UserDefaults.standard.integer(forKey: "modalita")) ?? .romaji
        skin = Skin(rawValue: UserDefaults.standard.string(forKey: "skin") ?? "") ?? .automatica
    }

    func usa(_ dizionario: Dizionario) {
        self.dizionario = dizionario
        aggiornaSuggerimenti()
    }

    // MARK: - Tasti

    func lettera(_ tasto: String) {
        scrivi(maiuscole == .no ? tasto : tasto.uppercased())
        if maiuscole == .una { maiuscole = .no }
        accenti = []
    }

    func spazio() {
        // Doppio spazio veloce dopo una parola: diventa ". " come sulla tastiera di Apple
        let adesso = Date()
        if adesso.timeIntervalSince(ultimoSpazio) < 0.4,
           testoPrima.hasSuffix(" "),
           let precedente = testoPrima.dropLast().last, precedente.isLetter || precedente.isNumber {
            cancella(1)
            scrivi(". ")
            ultimoSpazio = .distantPast
            return
        }
        ultimoSpazio = adesso
        scrivi(" ")
    }

    func invio() {
        scrivi("\n")
    }

    func cancellaUno() {
        cancella(1)
    }

    func premiMaiuscole() {
        switch maiuscole {
        case .no: maiuscole = .una
        case .una: maiuscole = .no
        case .blocco: maiuscole = .no
        }
    }

    func bloccaMaiuscole() {
        maiuscole = .blocco
    }

    func cambiaModalita() {
        let tutte = Modalita.allCases
        modalita = tutte[(modalita.rawValue + 1) % tutte.count]
        aggiornaSuggerimenti()
    }

    /// Tocchi un suggerimento: la parola italiana diventa giapponese
    func usaSuggerimento(_ suggerimento: Suggerimento) {
        cancella(parola.count)
        scrivi(suggerimento.voce.testo(modalita) + (modalita == .romaji ? " " : ""))
    }

    func usaAccento(_ lettera: String) {
        scrivi(maiuscole == .no ? lettera : lettera.uppercased())
        if maiuscole == .una { maiuscole = .no }
        accenti = []
    }

    // MARK: - Testo cambiato

    func testoCambiato(prima: String, invio: UIReturnKeyType?) {
        testoPrima = prima
        parola = Self.ultimaParola(in: prima)
        tastoInvio = Self.nomeInvio(invio)

        if maiuscole != .blocco {
            let finale = prima.trimmingCharacters(in: .whitespaces).last
            let fineFrase = prima.hasSuffix(" ") && (finale == "." || finale == "!" || finale == "?")
            if prima.isEmpty || fineFrase || prima.hasSuffix("\n") {
                maiuscole = .una
            } else if !parola.isEmpty, maiuscole == .una, !prima.hasSuffix(" ") {
                maiuscole = .no
            }
        }
        aggiornaSuggerimenti()
    }

    private func aggiornaSuggerimenti() {
        guard let dizionario, !parola.isEmpty else {
            suggerimenti = []
            return
        }
        let risultato = dizionario.cerca(parola)
        suggerimenti = risultato.voci.map { Suggerimento(voce: $0, esatto: risultato.esatta) }
    }

    static func ultimaParola(in testo: String) -> String {
        var parola = ""
        for carattere in testo.reversed() {
            guard carattere.isLetter || carattere == "'" else { break }
            parola.insert(carattere, at: parola.startIndex)
        }
        // "l'acqua": la parola da tradurre è "acqua"
        if let apostrofo = parola.lastIndex(of: "'") {
            parola = String(parola[parola.index(after: apostrofo)...])
        }
        return parola
    }

    static func nomeInvio(_ tipo: UIReturnKeyType?) -> String {
        switch tipo ?? .default {
        case .go: return "vai"
        case .search, .google, .yahoo: return "cerca"
        case .send: return "invia"
        case .next: return "avanti"
        case .done: return "fine"
        case .join: return "entra"
        case .route: return "percorso"
        case .continue: return "continua"
        default: return "invio"
        }
    }
}
