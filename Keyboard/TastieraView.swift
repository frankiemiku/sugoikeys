import SwiftUI

struct TastieraView: View {
    @ObservedObject var stato: StatoTastiera
    let gestore: GestoreTocchi
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let colori = stato.skin.palette(schema)
        VStack(spacing: 0) {
            BarraView(stato: stato, barra: stato.barra, colori: colori)
            Group {
                if stato.pannello {
                    PannelloView(stato: stato, colori: colori)
                } else if stato.kaomoji {
                    KaomojiView(stato: stato, colori: colori)
                } else {
                    TastiView(stato: stato, tocchi: stato.tocchi, scia: stato.scia, gestore: gestore, colori: colori)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .background(
            // Lo sfondo sale fino in cima: su iOS 26 il sistema lascia una striscia sopra la tastiera
            ZStack {
                colori.fondo
                Retino(colore: colori.puntini).equatable()
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: Self.angolo, topTrailingRadius: Self.angolo, style: .continuous))
            .ignoresSafeArea()
        )
    }

    /// Su iOS 26 la tastiera ha gli angoli in alto arrotondati: lo sfondo segue la stessa curva
    private static var angolo: CGFloat {
        if #available(iOS 26, *) { return 26 }
        return 0
    }
}

// MARK: - Barra dei suggerimenti

private enum ElementoBarra: Identifiable {
    case traduzione(Suggerimento)
    case alternativa(String)

    var id: String {
        switch self {
        case .traduzione(let s): return "t" + s.id
        case .alternativa(let parola): return "a" + parola
        }
    }
}

private struct BarraView: View {
    @ObservedObject var stato: StatoTastiera
    @ObservedObject var barra: StatoBarra
    let colori: Palette

    /// Al massimo tre: le traduzioni, e dopo una parola scritta col dito le altre parole possibili
    private var elementi: [ElementoBarra] {
        let traduzioni = barra.suggerimenti.prefix(barra.alternative.isEmpty ? 3 : 2).map(ElementoBarra.traduzione)
        let altre = barra.alternative.prefix(3 - traduzioni.count).map(ElementoBarra.alternativa)
        return traduzioni + altre
    }

    var body: some View {
        HStack(spacing: 6) {
            // Il pallino: tocca per passare da romaji a kana a kanji
            Button(action: stato.cambiaModalita) {
                Text(stato.modalita.pallino)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(colori.sulRosa)
                    .frame(width: 34, height: 34)
                    .vetro(in: Circle(), tinta: colori.rosa, interattivo: true, altrimenti: colori.rosa)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Scrittura: \(stato.modalita.nome)")

            Group {
                if !barra.accenti.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(barra.accenti, id: \.self) { lettera in
                            Button { stato.usaAccento(lettera) } label: {
                                Text(stato.maiuscole == .no ? lettera : lettera.uppercased())
                                    .font(.system(size: 20))
                                    .foregroundStyle(colori.testo)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else if elementi.isEmpty {
                    Text(barra.sconosciuta ? "(・_・;) non la conosco" : "ようこそ (•ω•)ノ")
                        .font(.system(size: 13))
                        .foregroundStyle(colori.testoSecondario)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                } else {
                    HStack(spacing: 0) {
                        ForEach(Array(elementi.enumerated()), id: \.element.id) { indice, elemento in
                            if indice > 0 {
                                Rectangle().fill(colori.puntini).frame(width: 1, height: 20)
                            }
                            switch elemento {
                            case .traduzione(let suggerimento):
                                SuggerimentoView(suggerimento: suggerimento, modalita: stato.modalita, colori: colori)
                                    .contentShape(Rectangle())
                                    .onTapGesture { stato.usaSuggerimento(suggerimento) }
                            case .alternativa(let parola):
                                Text(parola)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(colori.acqua)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .contentShape(Rectangle())
                                    .onTapGesture { stato.usaAlternativa(parola) }
                                    .accessibilityLabel("Invece: \(parola)")
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .vetro(in: Capsule(), altrimenti: colori.barra.opacity(0.92))

            Button { stato.pannello.toggle() } label: {
                Image(systemName: stato.pannello ? "keyboard" : "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(colori.testoSecondario)
                    .frame(width: 34, height: 34)
                    .vetro(in: Circle(), interattivo: true, altrimenti: colori.tasto)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(stato.pannello ? "Torna ai tasti" : "Impostazioni")
        }
        .padding(.horizontal, 6)
        .frame(height: 44)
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

/// I tasti sono disegnati tutti insieme in un Canvas: un solo disegno invece di 33 viste,
/// e i tocchi li gestisce GestoreTocchi con la stessa Disposizione.
private struct TastiView: View {
    @ObservedObject var stato: StatoTastiera
    @ObservedObject var tocchi: StatoTocchi
    let scia: StatoScia
    let gestore: GestoreTocchi
    let colori: Palette

    var body: some View {
        ZStack {
            Canvas { contesto, dimensioni in
                disegna(&contesto, dimensioni)
            }
            SciaView(scia: scia, colore: colori.rosa)
            SuperficieTocchi(gestore: gestore)
                .accessibilityLabel("Tasti")
        }
    }

    private func disegna(_ contesto: inout GraphicsContext, _ dimensioni: CGSize) {
        let tasti = Disposizione.tasti(livello: stato.livello, larghezza: dimensioni.width, altezza: dimensioni.height, globo: stato.mostraGlobo)
        for (i, tasto) in tasti.enumerated() {
            let r = tasto.riquadro
            let premuto = tocchi.premuti.contains(i)
            let acceso = tasto.tipo == .invio || (tasto.tipo == .maiuscole && stato.maiuscole != .no)
            let fondo: Color
            if premuto {
                fondo = colori.acquaChiaro
            } else if acceso {
                fondo = colori.rosa
            } else if Self.speciale(tasto.tipo) {
                fondo = colori.tastoSpeciale
            } else {
                fondo = colori.tasto
            }
            let rettangolo = CGRect(x: r.x, y: r.y, width: r.larghezza, height: r.altezza).insetBy(dx: 3, dy: 5)
            // Ombra dura verde acqua sotto, come i bottoni del sito; premuto, il tasto si abbassa
            if !premuto {
                contesto.fill(Path(roundedRect: rettangolo.offsetBy(dx: 0, dy: 2), cornerRadius: 5), with: .color(colori.ombra))
            }
            let forma = rettangolo.offsetBy(dx: 0, dy: premuto ? 1 : 0)
            contesto.fill(Path(roundedRect: forma, cornerRadius: 5), with: .color(fondo))

            let centro = CGPoint(x: forma.midX, y: forma.midY)
            let colore = acceso && !premuto ? colori.sulRosa : colori.testo
            switch tasto.tipo {
            case .carattere(let c):
                let mostrato = stato.livello == .lettere && stato.maiuscole != .no ? c.uppercased() : c
                contesto.draw(Text(mostrato).font(.system(size: 22)).foregroundStyle(colore), at: centro)
            case .maiuscole:
                simbolo(&contesto, stato.maiuscole == .blocco ? "capslock.fill" : (stato.maiuscole == .una ? "shift.fill" : "shift"), colore, centro)
            case .cancella:
                simbolo(&contesto, "delete.left", colore, centro)
            case .globo:
                simbolo(&contesto, "globe", colore, centro)
            case .livello(let livello):
                let nome = livello == .lettere ? "ABC" : (livello == .numeri ? "123" : "#+=")
                contesto.draw(Text(nome).font(.system(size: 15)).foregroundStyle(colore), at: centro)
            case .kaomoji:
                contesto.draw(Text("(^ω^)").font(.system(size: 12)).foregroundStyle(colore), at: centro)
            case .spazio:
                contesto.draw(Text("spazio").font(.system(size: 15)).foregroundStyle(colori.testoSecondario), at: centro)
            case .invio:
                contesto.draw(Text(stato.tastoInvio).font(.system(size: 15, weight: .semibold)).foregroundStyle(colore), at: centro)
            }
        }
    }

    private func simbolo(_ contesto: inout GraphicsContext, _ nome: String, _ colore: Color, _ centro: CGPoint) {
        var immagine = contesto.resolve(Image(systemName: nome))
        immagine.shading = .color(colore)
        contesto.draw(immagine, at: centro)
    }

    private static func speciale(_ tipo: TipoTasto) -> Bool {
        switch tipo {
        case .carattere, .spazio: return false
        default: return true
        }
    }
}

/// La linea rosa che segue il dito quando scrivi trascinando
private struct SciaView: View {
    @ObservedObject var scia: StatoScia
    let colore: Color

    /// La coda si divide in pezzi: i più vecchi sottili e trasparenti, i più nuovi spessi e pieni
    private static let pezzi = 10
    /// Oltre questi punti la coda sparisce: non copre i tasti già passati
    private static let massimoPunti = 70

    var body: some View {
        Canvas { contesto, _ in
            let tutti = scia.punti
            guard tutti.count > 1 else { return }
            let punti = tutti.suffix(Self.massimoPunti)
            let inizio = punti.startIndex
            let quanti = punti.count
            // Pochi pezzi invece di un tratto per segmento: si disegna in fretta anche con tanti punti
            for pezzo in 0..<Self.pezzi {
                let da = inizio + quanti * pezzo / Self.pezzi
                let a = min(punti.endIndex - 1, inizio + quanti * (pezzo + 1) / Self.pezzi)
                guard a > da else { continue }
                let t = Double(pezzo + 1) / Double(Self.pezzi)   // 0 coda vecchia, 1 sotto il dito
                var linea = Path()
                linea.addLines(Array(punti[da...a]))
                contesto.stroke(linea, with: .color(colore.opacity(0.12 + 0.7 * t * t)),
                                style: StrokeStyle(lineWidth: 1.5 + 5.5 * t, lineCap: .round, lineJoin: .round))
            }
            // Sotto il dito: una stellina piccola e trasparente, che non copre le lettere
            if let dito = punti.last {
                contesto.fill(Path(ellipseIn: CGRect(x: dito.x - 11, y: dito.y - 11, width: 22, height: 22)),
                              with: .color(colore.opacity(0.14)))
                contesto.fill(Self.stellina(in: dito, raggio: 6), with: .color(colore.opacity(0.55)))
            }
        }
        .allowsHitTesting(false)
    }

    /// Stella a quattro punte con i lati curvi, come lo scintillio delle grafiche anni 2000
    private static func stellina(in centro: CGPoint, raggio r: CGFloat) -> Path {
        var p = Path()
        let punte = [CGPoint(x: 0, y: -r), CGPoint(x: r, y: 0), CGPoint(x: 0, y: r), CGPoint(x: -r, y: 0)]
        p.move(to: CGPoint(x: centro.x + punte[0].x, y: centro.y + punte[0].y))
        for i in 1...4 {
            let punta = punte[i % 4]
            p.addQuadCurve(to: CGPoint(x: centro.x + punta.x, y: centro.y + punta.y), control: centro)
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Kaomoji

private struct KaomojiView: View {
    @ObservedObject var stato: StatoTastiera
    let colori: Palette

    private let colonne = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        let categoria = Kaomoji.categorie.first { $0.id == stato.categoriaKaomoji } ?? Kaomoji.categorie[0]
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Kaomoji.categorie) { altra in
                        let scelta = altra.id == categoria.id
                        Button { stato.categoriaKaomoji = altra.id } label: {
                            Text(altra.nome)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(scelta ? colori.sulRosa : colori.testo)
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .frame(height: 28)
                                .vetro(in: Capsule(), tinta: scelta ? colori.rosa : nil, interattivo: true, altrimenti: scelta ? colori.rosa : colori.tasto)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 6)
            }
            .frame(height: 38)

            ScrollView {
                LazyVGrid(columns: colonne, spacing: 8) {
                    ForEach(categoria.lista, id: \.self) { kaomoji in
                        Button { stato.scriviKaomoji(kaomoji) } label: {
                            Text(kaomoji)
                                .font(.system(size: 15))
                                .foregroundStyle(colori.testo)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .padding(.horizontal, 4)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(colori.tasto)
                                        .shadow(color: colori.ombra, radius: 0, x: 0, y: 2)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
            }
            // Cambiando categoria si riparte dall'alto
            .id(categoria.id)

            HStack(spacing: 6) {
                TastoSemplice(colori: colori, speciale: true, larghezza: 64, azione: { stato.kaomoji = false }) {
                    Text("ABC").font(.system(size: 15))
                }
                TastoSemplice(colori: colori, azione: stato.spazio) {
                    Text("spazio").font(.system(size: 15)).foregroundStyle(colori.testoSecondario)
                }
                TastoSemplice(colori: colori, speciale: true, larghezza: 64, azione: stato.cancellaUno) {
                    Image(systemName: "delete.left")
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .frame(height: 54)
        }
    }
}

private struct TastoSemplice<Contenuto: View>: View {
    let colori: Palette
    var speciale = false
    var larghezza: CGFloat?
    let azione: () -> Void
    @ViewBuilder let contenuto: () -> Contenuto

    var body: some View {
        Button(action: azione) {
            contenuto()
                .foregroundStyle(colori.testo)
                .frame(maxWidth: larghezza == nil ? .infinity : larghezza, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(speciale ? colori.tastoSpeciale : colori.tasto)
                        .shadow(color: colori.ombra, radius: 0, x: 0, y: 2)
                )
        }
        .buttonStyle(.plain)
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

            // Due colonne: si vede tutto senza scorrere
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    Etichetta(testo: "SCRITTURA", colori: colori)
                    ForEach(Modalita.allCases) { modalita in
                        Scelta(
                            titolo: modalita.nome,
                            dettaglio: modalita.esempio,
                            scelta: stato.modalita == modalita,
                            colori: colori
                        ) { stato.modalita = modalita }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Etichetta(testo: "SKIN", colori: colori)
                    ForEach(Skin.allCases) { skin in
                        Scelta(
                            titolo: skin.nome,
                            dettaglio: skin == .automatica ? "segue l'iPhone" : (skin == .sugoiLight ? "light" : "dark"),
                            scelta: stato.skin == skin,
                            colori: colori
                        ) { stato.skin = skin }
                    }
                }
            }
            .padding(8)
            Spacer(minLength: 0)
        }
        .background(colori.tasto.opacity(0.85))
    }
}

private struct Etichetta: View {
    let testo: String
    let colori: Palette

    var body: some View {
        Text(testo).font(.system(size: 10, weight: .heavy)).foregroundStyle(colori.testoSecondario)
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
            HStack(spacing: 6) {
                Image(systemName: scelta ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 14))
                    .foregroundStyle(scelta ? colori.rosa : colori.testoSecondario)
                VStack(alignment: .leading, spacing: 1) {
                    Text(titolo).font(.system(size: 14, weight: .semibold)).foregroundStyle(colori.testo)
                    Text(dettaglio).font(.system(size: 10)).foregroundStyle(colori.testoSecondario)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(scelta ? colori.tastoSpeciale : colori.tasto)
                    .shadow(color: colori.ombra, radius: 0, x: 0, y: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
