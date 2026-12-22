import SwiftUI
import UIKit

/// Tutti i tocchi sui tasti passano da qui, con UIKit: segue più dita insieme
/// (scrivere veloce con due pollici) e il dito trascinato sulle lettere.
@MainActor
final class GestoreTocchi {
    private struct Tocco {
        var indice: Int?
        let inizio: CGPoint
        var scia = false
        var lungo = false
        var usato = false
        var cursore = false
        var cursoreX: CGFloat
    }

    private unowned let stato: StatoTastiera
    private var tocchi: [ObjectIdentifier: Tocco] = [:]
    private var tasti: [Tasto] = []
    private var larghezzaTasto: CGFloat = 40
    private var timer: Timer?
    private var timerDi: ObjectIdentifier?
    private var azioneTimer: ((Int) -> TimeInterval?)?
    private var ripetizioni = 0

    // Scrittura col dito: dove il dito si ferma un attimo (le doppie, come in "notte")
    private var soste: [CGPoint] = []
    private var ancora: CGPoint = .zero
    private var ancoraTempo: TimeInterval = 0
    private var ancoraIniziale = true
    /// Un dito fermo per almeno tanto è una sosta voluta, non un rallentamento in curva
    private static let durataSosta: TimeInterval = 0.14

    init(stato: StatoTastiera) {
        self.stato = stato
    }

    func inizio(_ id: ObjectIdentifier, _ p: CGPoint, _ dimensioni: CGSize) {
        // Mentre il dito scrive una parola trascinando, gli altri tocchi non contano
        guard !tocchi.values.contains(where: { $0.scia }) else { return }
        tasti = Disposizione.tasti(livello: stato.livello, larghezza: dimensioni.width, altezza: dimensioni.height, globo: stato.mostraGlobo)
        larghezzaTasto = Disposizione.larghezzaTasto(dimensioni.width)

        // Un secondo dito mentre il primo è ancora giù: il primo tasto vale subito, come sull'iPhone
        for (altro, var tocco) in tocchi where !tocco.usato && !tocco.lungo && !tocco.cursore {
            if let i = tocco.indice, tasti.indices.contains(i), tasti[i].tipo != .cancella {
                premi(tasti[i].tipo)
            }
            tocco.usato = true
            togliPremuto(tocco.indice)
            if timerDi == altro { fermaTimer() }
            tocchi[altro] = tocco
        }

        let indice = Disposizione.indice(in: tasti, a: Punto(x: p.x, y: p.y))
        tocchi[id] = Tocco(indice: indice, inizio: p, cursoreX: p.x)
        if let indice { stato.tocchi.premuti.insert(indice) }
        guard let indice else { return }

        switch tasti[indice].tipo {
        case .cancella:
            // Cancella subito, poi continua finché il dito resta giù, sempre più veloce
            stato.cancellaUno()
            avviaTimer(per: id, dopo: 0.45) { [weak self] volte in
                self?.stato.cancellaUno()
                return volte < 20 ? 0.09 : 0.05
            }
        case .carattere(let c) where stato.livello == .lettere && Disposizione.accenti[c] != nil:
            avviaTimer(per: id, dopo: 0.4) { [weak self] _ in
                guard let self, var tocco = self.tocchi[id], !tocco.scia else { return nil }
                tocco.lungo = true
                self.tocchi[id] = tocco
                self.stato.mostraAccenti(c)
                return nil
            }
        default:
            break
        }
    }

    func muovi(_ id: ObjectIdentifier, _ p: CGPoint) {
        guard var tocco = tocchi[id], !tocco.usato else { return }
        defer { tocchi[id] = tocco }

        if tocco.scia {
            segnaSosta(p)
            if let ultimo = stato.scia.punti.last, hypot(p.x - ultimo.x, p.y - ultimo.y) < 2 { return }
            stato.scia.punti.append(p)
            return
        }

        guard let indice = tocco.indice, tasti.indices.contains(indice) else { return }
        let spostamento = hypot(p.x - tocco.inizio.x, p.y - tocco.inizio.y)

        switch tasti[indice].tipo {
        case .spazio:
            // Trascina sullo spazio per spostare il cursore
            if tocco.cursore || abs(p.x - tocco.inizio.x) > 14 {
                tocco.cursore = true
                togliPremuto(tocco.indice)
                let passi = Int((p.x - tocco.cursoreX) / 9)
                if passi != 0 {
                    stato.spostaCursore(passi)
                    tocco.cursoreX += CGFloat(passi) * 9
                }
            }
        case .carattere where stato.livello == .lettere && !tocco.lungo && tocchi.count == 1 && stato.scorrimento != nil:
            // Il dito parte da una lettera e si sposta: si scrive trascinando
            if spostamento > max(18, larghezzaTasto * 0.55) {
                tocco.scia = true
                if timerDi == id { fermaTimer() }
                togliPremuto(tocco.indice)
                stato.scia.punti = [tocco.inizio, p]
                soste = []
                ancora = p
                ancoraTempo = ProcessInfo.processInfo.systemUptime
                ancoraIniziale = true
            }
        case .cancella:
            break
        default:
            // Scivolando su un altro tasto vale quello dove si alza il dito
            let nuovo = Disposizione.indice(in: tasti, a: Punto(x: p.x, y: p.y))
            if nuovo != tocco.indice, !tocco.lungo {
                togliPremuto(tocco.indice)
                if let nuovo { stato.tocchi.premuti.insert(nuovo) }
                tocco.indice = nuovo
                if timerDi == id { fermaTimer() }
            }
        }
    }

    func fine(_ id: ObjectIdentifier, _ p: CGPoint) {
        guard let tocco = tocchi.removeValue(forKey: id) else { return }
        if timerDi == id { fermaTimer() }
        togliPremuto(tocco.indice)

        if tocco.scia {
            var traccia = stato.scia.punti
            traccia.append(p)
            stato.scia.punti = []
            scriviTraccia(traccia)
            return
        }
        guard !tocco.usato, !tocco.lungo, !tocco.cursore,
              let indice = tocco.indice, tasti.indices.contains(indice),
              tasti[indice].tipo != .cancella else { return }
        premi(tasti[indice].tipo)
    }

    func annulla(_ id: ObjectIdentifier) {
        guard let tocco = tocchi.removeValue(forKey: id) else { return }
        if timerDi == id { fermaTimer() }
        togliPremuto(tocco.indice)
        if tocco.scia { stato.scia.punti = [] }
    }

    /// Il dito si è allontanato dal punto dove era: se ci è rimasto abbastanza, era una sosta.
    /// Non conta la partenza (il dito appoggiato prima di muoversi) né l'arrivo.
    private func segnaSosta(_ p: CGPoint) {
        guard hypot(p.x - ancora.x, p.y - ancora.y) > larghezzaTasto * 0.35 else { return }
        let adesso = ProcessInfo.processInfo.systemUptime
        if !ancoraIniziale, adesso - ancoraTempo >= Self.durataSosta { soste.append(ancora) }
        ancora = p
        ancoraTempo = adesso
        ancoraIniziale = false
    }

    private func scriviTraccia(_ traccia: [CGPoint]) {
        guard let scorrimento = stato.scorrimento,
              let tastiera = Scorrimento.Tastiera(tasti: tasti) else { return }
        let parole = scorrimento.indovina(traccia: traccia.map { Punto(x: $0.x, y: $0.y) }, tastiera: tastiera,
                                          soste: soste.map { Punto(x: $0.x, y: $0.y) })
        soste = []
        stato.parolaScorsa(parole)
    }

    private func premi(_ tipo: TipoTasto) {
        switch tipo {
        case .carattere(let c): stato.lettera(c)
        case .maiuscole: stato.premiMaiuscole()
        case .cancella: stato.cancellaUno()
        case .livello(let livello): stato.livello = livello
        case .globo: stato.prossimaTastiera()
        case .kaomoji: stato.kaomoji = true
        case .spazio: stato.spazio()
        case .invio: stato.invio()
        }
    }

    private func togliPremuto(_ indice: Int?) {
        if let indice { stato.tocchi.premuti.remove(indice) }
    }

    /// L'azione restituisce fra quanti secondi ripetere, o nil per fermarsi
    private func avviaTimer(per id: ObjectIdentifier, dopo: TimeInterval, _ azione: @escaping (Int) -> TimeInterval?) {
        fermaTimer()
        timerDi = id
        azioneTimer = azione
        ripetizioni = 0
        programma(dopo)
    }

    private func programma(_ attesa: TimeInterval) {
        timer = Timer.scheduledTimer(withTimeInterval: attesa, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.scatta() }
        }
    }

    private func scatta() {
        guard timerDi != nil, let azione = azioneTimer else { return }
        ripetizioni += 1
        if let prossima = azione(ripetizioni) {
            programma(prossima)
        } else {
            timerDi = nil
            azioneTimer = nil
        }
    }

    private func fermaTimer() {
        timer?.invalidate()
        timer = nil
        timerDi = nil
        azioneTimer = nil
    }
}

/// Una vista trasparente sopra i tasti che riceve i tocchi
final class VistaTocchi: UIView {
    var gestore: GestoreTocchi?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        isExclusiveTouch = false
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) { nil }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for tocco in touches { gestore?.inizio(ObjectIdentifier(tocco), tocco.location(in: self), bounds.size) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for tocco in touches { gestore?.muovi(ObjectIdentifier(tocco), tocco.location(in: self)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for tocco in touches { gestore?.fine(ObjectIdentifier(tocco), tocco.location(in: self)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for tocco in touches { gestore?.annulla(ObjectIdentifier(tocco)) }
    }
}

struct SuperficieTocchi: UIViewRepresentable {
    let gestore: GestoreTocchi

    func makeUIView(context: Context) -> VistaTocchi {
        let vista = VistaTocchi()
        vista.gestore = gestore
        return vista
    }

    func updateUIView(_ vista: VistaTocchi, context: Context) {
        vista.gestore = gestore
    }
}
