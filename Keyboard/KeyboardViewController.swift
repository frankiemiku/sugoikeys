import SwiftUI
import UIKit

/// Il punto d'ingresso della tastiera: iOS crea questa classe quando la tastiera compare.
/// Scrive solo nel campo di testo con textDocumentProxy: non ha accesso a internet
/// né ad altro, perché nell'Info.plist RequestsOpenAccess è false.
final class KeyboardViewController: UIInputViewController {
    private let stato = StatoTastiera()
    private lazy var gestore = GestoreTocchi(stato: stato)
    private var altezza: NSLayoutConstraint?
    private var ultimaModifica = Date.distantPast

    override func viewDidLoad() {
        super.viewDidLoad()

        stato.scrivi = { [weak self] testo in
            self?.textDocumentProxy.insertText(testo)
            self?.ultimaModifica = Date()
            self?.stato.haScritto(testo)
        }
        stato.cancella = { [weak self] quanti in
            for _ in 0..<quanti { self?.textDocumentProxy.deleteBackward() }
            self?.ultimaModifica = Date()
            self?.stato.haCancellato(quanti)
        }
        stato.spostaCursore = { [weak self] passi in
            self?.textDocumentProxy.adjustTextPosition(byCharacterOffset: passi)
            self?.aggiornaDopo(fra: 0.05)
        }
        stato.prossimaTastiera = { [weak self] in
            self?.advanceToNextInputMode()
        }

        let vista = UIHostingController(rootView: TastieraView(stato: stato, gestore: gestore))
        vista.view.backgroundColor = .clear
        vista.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(vista)
        view.addSubview(vista.view)
        NSLayoutConstraint.activate([
            vista.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            vista.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            vista.view.topAnchor.constraint(equalTo: view.topAnchor),
            vista.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        vista.didMove(toParent: self)

        let altezza = view.heightAnchor.constraint(equalToConstant: 272)
        altezza.priority = UILayoutPriority(999)
        altezza.isActive = true
        self.altezza = altezza

        // Rientrando nell'app con la tastiera aperta, i disegni vanno rifatti
        NotificationCenter.default.addObserver(forName: .NSExtensionHostWillEnterForeground, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stato.ridisegna += 1 }
        }

        // Il dizionario si legge in sottofondo: la tastiera compare subito
        let cartella = Bundle.main.resourceURL ?? Bundle.main.bundleURL
        Task.detached(priority: .userInitiated) {
            let dizionario = Dizionario.carica(cartella: cartella)
            let scorrimento = Scorrimento.carica(cartella: cartella)
            await MainActor.run { [weak self] in
                self?.stato.usa(dizionario, scorrimento)
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        stato.ridisegna += 1
        aggiorna()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // iOS ritarda i tocchi vicino ai bordi dello schermo (per i gesti di sistema):
        // sulla riga in basso i tasti sembravano lenti
        view.window?.gestureRecognizers?.forEach { $0.delaysTouchesBegan = false }
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if stato.mostraGlobo != needsInputModeSwitchKey {
            stato.mostraGlobo = needsInputModeSwitchKey
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        aggiornaDopo()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        aggiornaDopo()
    }

    /// Rilegge il campo di testo al giro successivo, quando l'app ha finito di aggiornarlo.
    /// Più avvisi di fila diventano una lettura sola.
    private var letturaInAttesa = false
    private func aggiornaDopo(fra secondi: Double = 0) {
        guard !letturaInAttesa else { return }
        letturaInAttesa = true
        DispatchQueue.main.asyncAfter(deadline: .now() + secondi) { [weak self] in
            self?.letturaInAttesa = false
            self?.aggiorna()
        }
    }

    private func aggiorna() {
        let prima = textDocumentProxy.documentContextBeforeInput ?? ""
        // Subito dopo un tasto alcune app danno ancora il testo vecchio:
        // se non coincide con quello che la tastiera sa di aver scritto, riprova tra poco
        if Date().timeIntervalSince(ultimaModifica) < 0.3, !stato.coincide(con: prima) {
            aggiornaDopo(fra: 0.35)
            return
        }
        stato.testoCambiato(prima: prima, invio: textDocumentProxy.returnKeyType)
    }
}
