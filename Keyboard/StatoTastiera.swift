import SwiftUI
import UIKit

/// Un suggerimento nella barra in alto.
struct Suggerimento: Identifiable, Equatable {
    let voce: Voce
    /// false se è il completamento di una parola non ancora finita
    let esatto: Bool
    /// Quante lettere prende il posto: la parola, o tutta la frase ("come va" → 元気)
    let sostituisce: Int
    var id: String { voce.italiano + "\t" + voce.scrittura }
}

/// Quello che cambia a ogni lettera sta qui, separato dal resto:
/// così a ogni tasto si ridisegna solo la barra, non tutta la tastiera.
@MainActor
final class StatoBarra: ObservableObject {
    @Published var parola = ""
    @Published var suggerimenti: [Suggerimento] = []
    @Published var accenti: [String] = []
    /// Altre parole possibili dopo averne scritta una col dito
    @Published var alternative: [String] = []
    /// true solo se la parola è abbastanza lunga e non c'è nel dizionario
    @Published var sconosciuta = false
}

/// I tasti premuti: li guarda solo il disegno dei tasti.
@MainActor
final class StatoTocchi: ObservableObject {
    @Published var premuti: Set<Int> = []
}

/// La scia del dito che scrive trascinando: cambia a ogni movimento, la guarda solo il suo disegno.
@MainActor
final class StatoScia: ObservableObject {
    @Published var punti: [CGPoint] = []
}

/// Tutto quello che la tastiera ricorda mentre scrivi.
/// Le preferenze stanno nelle UserDefaults della tastiera: non le vede nessun altro.
@MainActor
final class StatoTastiera: ObservableObject {
    @Published var livello: Livello = .lettere
    @Published var maiuscole: Maiuscole = .una
    @Published var pannello = false
    @Published var kaomoji = false
    @Published var mostraGlobo = true
    @Published var tastoInvio = "invio"
    /// Cambia quando la tastiera ricompare: tasti e retino si ridisegnano da capo
    @Published var ridisegna = 0
    let barra = StatoBarra()
    let tocchi = StatoTocchi()
    let scia = StatoScia()

    @Published var modalita: Modalita {
        didSet { UserDefaults.standard.set(modalita.rawValue, forKey: "modalita") }
    }

    @Published var skin: Skin {
        didSet { UserDefaults.standard.set(skin.rawValue, forKey: "skin") }
    }

    @Published var categoriaKaomoji: String {
        didSet { UserDefaults.standard.set(categoriaKaomoji, forKey: "categoriaKaomoji") }
    }

    var scrivi: (String) -> Void = { _ in }
    var cancella: (Int) -> Void = { _ in }
    var spostaCursore: (Int) -> Void = { _ in }
    var prossimaTastiera: () -> Void = {}

    private(set) var scorrimento: Scorrimento?
    private var dizionario: Dizionario?
    private var ultimoSpazio = Date.distantPast
    private var ultimoMaiuscole = Date.distantPast
    private var testoPrima = ""
    private var ultimaCercata: String?
    /// La kaomoji o la parola scritta col dito appena inserita: ⌫ la cancella tutta
    private var blocco: String?

    init() {
        modalita = Modalita(rawValue: UserDefaults.standard.integer(forKey: "modalita")) ?? .romaji
        skin = Skin(rawValue: UserDefaults.standard.string(forKey: "skin") ?? "") ?? .automatica
        let categoria = UserDefaults.standard.string(forKey: "categoriaKaomoji") ?? ""
        categoriaKaomoji = Kaomoji.categorie.contains { $0.id == categoria } ? categoria : Kaomoji.categorie[0].id
    }

    func usa(_ dizionario: Dizionario, _ scorrimento: Scorrimento?) {
        self.dizionario = dizionario
        self.scorrimento = scorrimento
        ultimaCercata = nil
        aggiornaSuggerimenti()
    }

    // MARK: - Tasti

    func lettera(_ tasto: String) {
        dimenticaBlocco()
        scrivi(maiuscole == .no || livello != .lettere ? tasto : tasto.uppercased())
        if maiuscole == .una { maiuscole = .no }
        cambia(\.accenti, a: [])
    }

    func spazio() {
        dimenticaBlocco()
        let adesso = Date()
        if adesso.timeIntervalSince(ultimoSpazio) < 0.4, Testo.doppioSpazioDiventaPunto(testoPrima) {
            cancella(1)
            scrivi(". ")
            ultimoSpazio = .distantPast
            return
        }
        ultimoSpazio = adesso
        scrivi(" ")
    }

    func invio() {
        dimenticaBlocco()
        scrivi("\n")
    }

    func cancellaUno() {
        let quanti = Testo.daCancellare(testo: testoPrima, blocco: blocco)
        dimenticaBlocco()
        cancella(quanti)
    }

    /// Un tocco accende la maiuscola, due tocchi veloci la bloccano
    func premiMaiuscole() {
        let adesso = Date()
        if adesso.timeIntervalSince(ultimoMaiuscole) < 0.3 {
            maiuscole = .blocco
            ultimoMaiuscole = .distantPast
            return
        }
        ultimoMaiuscole = adesso
        maiuscole = maiuscole == .no ? .una : .no
    }

    func cambiaModalita() {
        let tutte = Modalita.allCases
        modalita = tutte[(modalita.rawValue + 1) % tutte.count]
    }

    func mostraAccenti(_ tasto: String) {
        guard let varianti = Disposizione.accenti[tasto] else { return }
        cambia(\.accenti, a: varianti)
    }

    func usaAccento(_ lettera: String) {
        dimenticaBlocco()
        scrivi(maiuscole == .no ? lettera : lettera.uppercased())
        if maiuscole == .una { maiuscole = .no }
        cambia(\.accenti, a: [])
    }

    /// Tocchi un suggerimento: la parola italiana diventa giapponese
    func usaSuggerimento(_ suggerimento: Suggerimento) {
        let quanti = suggerimento.sostituisce
        dimenticaBlocco()
        cancella(quanti)
        scrivi(suggerimento.voce.testo(modalita) + (modalita == .romaji ? " " : ""))
    }

    func scriviKaomoji(_ kaomoji: String) {
        dimenticaBlocco()
        scrivi(kaomoji)
        blocco = kaomoji
    }

    // MARK: - Scrittura col dito

    func parolaScorsa(_ parole: [String]) {
        guard let prima = parole.first else { return }
        dimenticaBlocco()
        let parola = Testo.conMaiuscole(prima, maiuscole)
        scrivi((Testo.serveSpazioPrima(testoPrima) ? " " : "") + parola)
        blocco = parola
        if maiuscole == .una { maiuscole = .no }
        cambia(\.alternative, a: Array(parole.dropFirst()))
    }

    /// Tocchi un'altra parola possibile: prende il posto di quella scritta col dito
    func usaAlternativa(_ alternativa: String) {
        guard let scritta = blocco, testoPrima.hasSuffix(scritta) else { return }
        let parola = scritta.first?.isUppercase == true ? Testo.conMaiuscole(alternativa, .una) : alternativa
        var altre = barra.alternative
        if let i = altre.firstIndex(of: alternativa) { altre[i] = scritta.lowercased() }
        blocco = nil
        cancella(scritta.count)
        scrivi(parola)
        blocco = parola
        cambia(\.alternative, a: altre)
    }

    private func dimenticaBlocco() {
        blocco = nil
        cambia(\.alternative, a: [])
    }

    // MARK: - Testo cambiato

    /// Il testo prima del cursore, letto dal campo di testo.
    func testoCambiato(prima: String, invio: UIReturnKeyType?) {
        let nome = Self.nomeInvio(invio)
        if tastoInvio != nome { tastoInvio = nome }
        nuovoTesto(prima)
    }

    /// Dopo un tasto la tastiera sa già cosa ha scritto: non aspetta il campo di testo,
    /// che in alcune app si aggiorna in ritardo.
    func haScritto(_ testo: String) {
        nuovoTesto(testoPrima + testo)
    }

    func haCancellato(_ quanti: Int) {
        nuovoTesto(String(testoPrima.dropLast(quanti)))
    }

    /// true se il testo letto dal campo è quello che la tastiera ricorda
    func coincide(con prima: String) -> Bool {
        // Con testi lunghi l'app ne passa solo un pezzo: si confronta la fine
        if prima.count < 100 { return prima == testoPrima }
        return prima.suffix(100) == testoPrima.suffix(100)
    }

    private func nuovoTesto(_ prima: String) {
        // Basta la fine del testo: tenerlo corto rende ogni tasto più leggero
        testoPrima = String(prima.suffix(200))
        if let blocco, !testoPrima.hasSuffix(blocco) { dimenticaBlocco() }
        cambia(\.parola, a: Testo.ultimaParola(in: testoPrima))
        let nuove = Testo.maiuscole(dopo: testoPrima, attuale: maiuscole)
        if nuove != maiuscole { maiuscole = nuove }
        aggiornaSuggerimenti()
    }

    private func aggiornaSuggerimenti() {
        guard let dizionario else { return }
        let parola = barra.parola
        let frasi = Testo.frasi(in: testoPrima)
        // Stesse parole di prima: niente da rifare
        let cercata = parola + "\u{1}" + (frasi.first ?? "")
        if cercata == ultimaCercata { return }
        ultimaCercata = cercata
        guard !parola.isEmpty else {
            cambia(\.suggerimenti, a: [])
            cambia(\.sconosciuta, a: false)
            return
        }
        // Prima la frase intera, se le ultime parole ne formano una ("come va" → 元気, non 何 + 行く)
        var suggerimenti: [Suggerimento] = []
        if let frase = dizionario.cercaFrase(frasi) {
            suggerimenti = frase.voci.map { Suggerimento(voce: $0, esatto: true, sostituisce: frase.frase.count) }
        }
        let risultato = dizionario.cerca(parola)
        for voce in risultato.voci where suggerimenti.count < 3 && !suggerimenti.contains(where: { $0.voce.scrittura == voce.scrittura }) {
            suggerimenti.append(Suggerimento(voce: voce, esatto: risultato.esatta, sostituisce: parola.count))
        }
        cambia(\.suggerimenti, a: suggerimenti)
        // Gli articoli ci sono ma non si traducono: non sono parole sconosciute
        cambia(\.sconosciuta, a: suggerimenti.isEmpty && !risultato.esatta && parola.count >= 2)
    }

    /// Cambia un valore solo se è diverso: ogni cambio fa ridisegnare la barra
    private func cambia<Valore: Equatable>(_ campo: ReferenceWritableKeyPath<StatoBarra, Valore>, a valore: Valore) {
        if barra[keyPath: campo] != valore { barra[keyPath: campo] = valore }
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
