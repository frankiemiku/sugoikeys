import SwiftUI
import UIKit

/// Il punto d'ingresso della tastiera: iOS crea questa classe quando la tastiera compare.
/// Scrive solo nel campo di testo con textDocumentProxy: non ha accesso a internet
/// né ad altro, perché nell'Info.plist RequestsOpenAccess è false.
final class KeyboardViewController: UIInputViewController {
    private let stato = StatoTastiera()
    private var altezza: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()

        stato.scrivi = { [weak self] testo in
            self?.textDocumentProxy.insertText(testo)
            self?.aggiorna()
        }
        stato.cancella = { [weak self] quanti in
            for _ in 0..<quanti { self?.textDocumentProxy.deleteBackward() }
            self?.aggiorna()
        }
        stato.prossimaTastiera = { [weak self] in
            self?.advanceToNextInputMode()
        }

        let vista = UIHostingController(rootView: TastieraView(stato: stato))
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

        // Il dizionario si legge in sottofondo: la tastiera compare subito
        Task.detached(priority: .userInitiated) {
            let dizionario = Dizionario.carica()
            await MainActor.run { [weak self] in
                self?.stato.usa(dizionario)
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        aggiorna()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        stato.mostraGlobo = needsInputModeSwitchKey
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        aggiorna()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        aggiorna()
    }

    private func aggiorna() {
        stato.testoCambiato(
            prima: textDocumentProxy.documentContextBeforeInput ?? "",
            invio: textDocumentProxy.returnKeyType
        )
    }
}
