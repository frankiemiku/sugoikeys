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

/// I tasti sono viste semplici senza tocchi: i tocchi li gestisce GestoreTocchi con la stessa Disposizione.
/// Niente Canvas: nella tastiera, dopo essere usciti e rientrati nell'app, i Canvas restano vuoti.
private struct TastiView: View {
    @ObservedObject var stato: StatoTastiera
    @ObservedObject var tocchi: StatoTocchi
    let scia: StatoScia
    let gestore: GestoreTocchi
    let colori: Palette

    var body: some View {
        ZStack {
            GeometryReader { geometria in
                let tasti = Disposizione.tasti(livello: stato.livello, larghezza: geometria.size.width,
                                               altezza: geometria.size.height, globo: stato.mostraGlobo)
                ForEach(tasti.indices, id: \.self) { i in
                    tasto(tasti[i], premuto: tocchi.premuti.contains(i))
                }
            }
            SciaView(scia: scia, colore: colori.rosa)
            SuperficieTocchi(gestore: gestore)
                .accessibilityLabel("Tasti")
        }
    }

    private func tasto(_ tasto: Tasto, premuto: Bool) -> some View {
        let r = tasto.riquadro
        let acceso = tasto.tipo == .invio || (tasto.tipo == .maiuscole && stato.maiuscole != .no)
        let fondo: Color = premuto ? colori.acquaChiaro : acceso ? colori.rosa : Self.speciale(tasto.tipo) ? colori.tastoSpeciale : colori.tasto
        let colore = acceso && !premuto ? colori.sulRosa : colori.testo
        let forma = RoundedRectangle(cornerRadius: 5)
        return ZStack {
            // Ombra dura verde acqua sotto, come i bottoni del sito; premuto, il tasto si abbassa
            forma.fill(premuto ? Color.clear : colori.ombra).offset(y: 2)
            forma.fill(fondo).offset(y: premuto ? 1 : 0)
            etichetta(tasto.tipo, colore).fixedSize().offset(y: premuto ? 1 : 0)
        }
        .frame(width: max(0, r.larghezza - 6), height: max(0, r.altezza - 10))
        .position(x: r.x + r.larghezza / 2, y: r.y + r.altezza / 2)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func etichetta(_ tipo: TipoTasto, _ colore: Color) -> some View {
        switch tipo {
        case .carattere(let c):
            Text(stato.livello == .lettere && stato.maiuscole != .no ? c.uppercased() : c)
                .font(.system(size: 22)).foregroundStyle(colore)
        case .maiuscole:
            Image(systemName: stato.maiuscole == .blocco ? "capslock.fill" : (stato.maiuscole == .una ? "shift.fill" : "shift"))
                .foregroundStyle(colore)
        case .cancella:
            Image(systemName: "delete.left").foregroundStyle(colore)
        case .globo:
            Image(systemName: "globe").foregroundStyle(colore)
        case .livello(let livello):
            Text(livello == .lettere ? "ABC" : (livello == .numeri ? "123" : "#+="))
                .font(.system(size: 15)).foregroundStyle(colore)
        case .kaomoji:
            Text("(^ω^)").font(.system(size: 12)).foregroundStyle(colore)
        case .spazio:
            Text("spazio").font(.system(size: 15)).foregroundStyle(colori.testoSecondario)
        case .invio:
            Text(stato.tastoInvio).font(.system(size: 15, weight: .semibold)).foregroundStyle(colore)
        }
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

    /// La coda si divide in pezzi: i più vecchi un po' più sottili e trasparenti
    private static let pezzi = 12
    /// Oltre questi punti la coda sparisce: non copre i tasti già passati
    private static let massimoPunti = 70

    var body: some View {
        let tutti = scia.punti
        let punti = Array(tutti.suffix(Self.massimoPunti))
        ZStack {
            if punti.count > 1 {
                ForEach(0..<Self.pezzi, id: \.self) { pezzo in
                    let da = punti.count * pezzo / Self.pezzi
                    let a = min(punti.count - 1, punti.count * (pezzo + 1) / Self.pezzi)
                    if a > da {
                        let t = Double(pezzo + 1) / Double(Self.pezzi)   // 0 coda vecchia, 1 sotto il dito
                        // Punte piatte tra un pezzo e l'altro: le punte rotonde sovrapposte facevano dei pallini
                        let inizio = pezzo == 0 || da == 0
                        let fine = a == punti.count - 1
                        Pezzo(punti: Array(punti[da...a]))
                            .stroke(colore.opacity(0.25 + 0.6 * t),
                                    style: StrokeStyle(lineWidth: 4 + 1.5 * t, lineCap: inizio || fine ? .round : .butt, lineJoin: .round))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private struct Pezzo: Shape {
        let punti: [CGPoint]
        func path(in rettangolo: CGRect) -> Path {
            var p = Path()
            p.addLines(punti)
            return p
        }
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
