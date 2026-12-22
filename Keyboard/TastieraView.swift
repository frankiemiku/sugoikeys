import SwiftUI

/// Le righe dei tasti, come la tastiera italiana dell'iPhone
private enum Righe {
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
}

struct TastieraView: View {
    @ObservedObject var stato: StatoTastiera
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let colori = stato.skin.palette(schema)
        VStack(spacing: 0) {
            BarraView(stato: stato, colori: colori)
            if stato.pannello {
                PannelloView(stato: stato, colori: colori)
            } else {
                TastiView(stato: stato, colori: colori)
            }
        }
        .background(
            ZStack {
                colori.fondo
                Retino(colore: colori.puntini)
            }
        )
    }
}

// MARK: - Barra dei suggerimenti

private struct BarraView: View {
    @ObservedObject var stato: StatoTastiera
    let colori: Palette

    var body: some View {
        HStack(spacing: 6) {
            // Il pallino: tocca per passare da romaji a kana a kanji
            Button(action: stato.cambiaModalita) {
                Text(stato.modalita.pallino)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(colori.sulRosa)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(colori.rosa))
                    .overlay(Circle().stroke(colori.testo, lineWidth: 1.5))
            }
            .accessibilityLabel("Scrittura: \(stato.modalita.nome)")

            Group {
                if !stato.accenti.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(stato.accenti, id: \.self) { lettera in
                            Button { stato.usaAccento(lettera) } label: {
                                Text(stato.maiuscole == .no ? lettera : lettera.uppercased())
                                    .font(.system(size: 20))
                                    .foregroundStyle(colori.testo)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(RoundedRectangle(cornerRadius: 5).fill(colori.tasto))
                            }
                        }
                    }
                } else if stato.suggerimenti.isEmpty {
                    Text(stato.parola.isEmpty ? "ようこそ (•ω•)ノ" : "(・_・;) non la conosco")
                        .font(.system(size: 13))
                        .foregroundStyle(colori.testoSecondario)
                        .frame(maxWidth: .infinity)
                } else {
                    HStack(spacing: 0) {
                        ForEach(Array(stato.suggerimenti.enumerated()), id: \.element.id) { indice, suggerimento in
                            if indice > 0 {
                                Rectangle().fill(colori.puntini).frame(width: 1, height: 22)
                            }
                            SuggerimentoView(suggerimento: suggerimento, modalita: stato.modalita, colori: colori)
                                .contentShape(Rectangle())
                                .onTapGesture { stato.usaSuggerimento(suggerimento) }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button { stato.pannello.toggle() } label: {
                Image(systemName: stato.pannello ? "keyboard" : "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(colori.testoSecondario)
                    .frame(width: 32, height: 32)
            }
            .accessibilityLabel(stato.pannello ? "Torna ai tasti" : "Impostazioni")
        }
        .padding(.horizontal, 6)
        .frame(height: 44)
        .background(colori.barra.opacity(0.92))
        .overlay(alignment: .bottom) {
            Rectangle().fill(colori.acqua).frame(height: 2)
        }
    }
}

private struct SuggerimentoView: View {
    let suggerimento: Suggerimento
    let modalita: Modalita
    let colori: Palette

    var body: some View {
        let voce = suggerimento.voce
        VStack(spacing: 0) {
            Text(voce.testo(modalita))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(colori.rosa)
            // Sotto: la lettura in kanji, o la parola completata se non era finita
            if modalita == .kanji && voce.scrittura != voce.kana {
                Text(voce.kana).font(.system(size: 10)).foregroundStyle(colori.testoSecondario)
            } else if !suggerimento.esatto {
                Text(voce.italiano).font(.system(size: 10)).foregroundStyle(colori.testoSecondario)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Tasti

private struct TastiView: View {
    @ObservedObject var stato: StatoTastiera
    let colori: Palette

    private var righe: [[String]] {
        switch stato.livello {
        case .lettere: return Righe.lettere
        case .numeri: return Righe.numeri
        case .simboli: return Righe.simboli
        }
    }

    var body: some View {
        GeometryReader { spazio in
            let larghezza = (spazio.size.width - 6) / 10
            VStack(spacing: 0) {
                riga(righe[0], larghezza: larghezza)
                riga(righe[1], larghezza: larghezza)
                HStack(spacing: 0) {
                    terzaRigaSinistra(larghezza: larghezza * 1.4)
                    Spacer(minLength: 0)
                    ForEach(righe[2], id: \.self) { tasto in
                        tastoNormale(tasto, larghezza: stato.livello == .lettere ? larghezza : larghezza * 1.35)
                    }
                    Spacer(minLength: 0)
                    TastoView(colori: colori, speciale: true, larghezza: larghezza * 1.4, ripeti: true, azione: stato.cancellaUno) {
                        Image(systemName: "delete.left")
                    }
                }
                ultimaRiga(larghezza: larghezza)
            }
            .padding(.horizontal, 3)
            .padding(.top, 6)
        }
    }

    private func riga(_ tasti: [String], larghezza: CGFloat) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ForEach(tasti, id: \.self) { tastoNormale($0, larghezza: larghezza) }
            Spacer(minLength: 0)
        }
    }

    private func tastoNormale(_ tasto: String, larghezza: CGFloat) -> some View {
        let mostrato = stato.livello == .lettere && stato.maiuscole != .no ? tasto.uppercased() : tasto
        var accenti: (() -> Void)?
        if stato.livello == .lettere, let varianti = Righe.accenti[tasto] {
            accenti = { stato.accenti = varianti }
        }
        return TastoView(
            colori: colori,
            larghezza: larghezza,
            pressioneLunga: accenti,
            azione: { stato.lettera(tasto) }
        ) {
            Text(mostrato).font(.system(size: 22))
        }
    }

    @ViewBuilder
    private func terzaRigaSinistra(larghezza: CGFloat) -> some View {
        switch stato.livello {
        case .lettere:
            TastoView(
                colori: colori,
                speciale: stato.maiuscole == .no,
                acceso: stato.maiuscole != .no,
                larghezza: larghezza,
                doppioTocco: stato.bloccaMaiuscole,
                azione: stato.premiMaiuscole
            ) {
                Image(systemName: stato.maiuscole == .blocco ? "capslock.fill" : (stato.maiuscole == .una ? "shift.fill" : "shift"))
            }
        case .numeri:
            TastoView(colori: colori, speciale: true, larghezza: larghezza, azione: { stato.livello = .simboli }) {
                Text("#+=").font(.system(size: 15))
            }
        case .simboli:
            TastoView(colori: colori, speciale: true, larghezza: larghezza, azione: { stato.livello = .numeri }) {
                Text("123").font(.system(size: 15))
            }
        }
    }

    private func ultimaRiga(larghezza: CGFloat) -> some View {
        HStack(spacing: 0) {
            TastoView(colori: colori, speciale: true, larghezza: larghezza * 1.25, azione: {
                stato.livello = stato.livello == .lettere ? .numeri : .lettere
            }) {
                Text(stato.livello == .lettere ? "123" : "ABC").font(.system(size: 15))
            }
            if stato.mostraGlobo {
                TastoView(colori: colori, speciale: true, larghezza: larghezza * 1.25, azione: stato.prossimaTastiera) {
                    Image(systemName: "globe")
                }
            }
            TastoView(colori: colori, larghezza: nil, azione: stato.spazio) {
                Text("spazio").font(.system(size: 15)).foregroundStyle(colori.testoSecondario)
            }
            TastoView(colori: colori, acceso: true, larghezza: larghezza * 2.2, azione: stato.invio) {
                Text(stato.tastoInvio).font(.system(size: 15, weight: .semibold))
            }
        }
    }
}

/// Un tasto: fondo pieno, angoli piccoli e ombra dura verde acqua sotto, come i bottoni del sito
private struct TastoView<Contenuto: View>: View {
    let colori: Palette
    var speciale = false
    var acceso = false
    let larghezza: CGFloat?
    var ripeti = false
    var doppioTocco: (() -> Void)?
    var pressioneLunga: (() -> Void)?
    let azione: () -> Void
    @ViewBuilder let contenuto: () -> Contenuto

    // Non private: altrimenti Swift rende privato anche l'init automatico del tasto
    @State var premuto = false
    @State var lungo = false
    @State var attesa: Task<Void, Never>?
    @State var ultimoTocco = Date.distantPast

    var body: some View {
        let fondo = acceso ? colori.rosa : (speciale ? colori.tastoSpeciale : colori.tasto)
        contenuto()
            .foregroundStyle(acceso ? colori.sulRosa : colori.testo)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(premuto ? colori.acquaChiaro : fondo)
                    .shadow(color: colori.ombra, radius: 0, x: 0, y: premuto ? 0 : 2)
            )
            .offset(y: premuto ? 1 : 0)
            .padding(.horizontal, 3)
            .padding(.vertical, 5)
            .frame(width: larghezza)
            .frame(maxWidth: larghezza == nil ? .infinity : nil)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !premuto else { return }
                        premuto = true
                        lungo = false
                        inizia()
                    }
                    .onEnded { _ in
                        premuto = false
                        attesa?.cancel()
                        if !lungo && !ripeti { tocco() }
                    }
            )
    }

    private func inizia() {
        if ripeti {
            // Cancella subito, poi continua finché tieni premuto
            azione()
            attesa = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 450_000_000)
                while !Task.isCancelled {
                    azione()
                    try? await Task.sleep(nanoseconds: 90_000_000)
                }
            }
        } else if let pressioneLunga {
            attesa = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000)
                guard !Task.isCancelled else { return }
                lungo = true
                pressioneLunga()
            }
        }
    }

    private func tocco() {
        let adesso = Date()
        if let doppioTocco, adesso.timeIntervalSince(ultimoTocco) < 0.3 {
            doppioTocco()
            ultimoTocco = .distantPast
            return
        }
        ultimoTocco = adesso
        azione()
    }
}

// MARK: - Pannello delle impostazioni

private struct PannelloView: View {
    @ObservedObject var stato: StatoTastiera
    let colori: Palette

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("01")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundStyle(colori.sulRosa)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(colori.rosa)
                Text("IMPOSTAZIONI").font(.system(size: 12, weight: .heavy)).foregroundStyle(colori.testo)
                Text("設定").font(.system(size: 11)).foregroundStyle(colori.testoSecondario)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { _ in Circle().fill(colori.tasto).frame(width: 6, height: 6) }
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(RigheDiagonali(fondo: colori.acqua, righe: colori.acqua.opacity(0.75)))

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("SCRITTURA").font(.system(size: 11, weight: .heavy)).foregroundStyle(colori.testoSecondario)
                    ForEach(Modalita.allCases) { modalita in
                        Scelta(
                            titolo: modalita.nome,
                            dettaglio: modalita.esempio,
                            scelta: stato.modalita == modalita,
                            colori: colori
                        ) { stato.modalita = modalita }
                    }

                    Text("SKIN").font(.system(size: 11, weight: .heavy)).foregroundStyle(colori.testoSecondario)
                        .padding(.top, 4)
                    ForEach(Skin.allCases) { skin in
                        Scelta(
                            titolo: skin.nome,
                            dettaglio: skin == .automatica ? "segue il tema dell'iPhone" : (skin == .sugoiLight ? "argento ♪" : "notte ☾"),
                            scelta: stato.skin == skin,
                            colori: colori
                        ) { stato.skin = skin }
                    }
                }
                .padding(10)
            }
        }
        .background(colori.tasto.opacity(0.85))
    }
}

private struct Scelta: View {
    let titolo: String
    let dettaglio: String
    let scelta: Bool
    let colori: Palette
    let azione: () -> Void

    var body: some View {
        Button(action: azione) {
            HStack {
                Image(systemName: scelta ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(scelta ? colori.rosa : colori.testoSecondario)
                Text(titolo).font(.system(size: 15, weight: .semibold)).foregroundStyle(colori.testo)
                Spacer()
                Text(dettaglio).font(.system(size: 13)).foregroundStyle(colori.testoSecondario)
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(scelta ? colori.tastoSpeciale : colori.tasto)
                    .shadow(color: colori.ombra, radius: 0, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
