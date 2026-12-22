import SwiftUI

/// Colori delle skin, gli stessi del sito e dei dotfiles.
struct Palette {
    let fondo: Color
    let puntini: Color
    let tasto: Color
    let tastoSpeciale: Color
    let testo: Color
    let testoSecondario: Color
    let acqua: Color
    let acquaChiaro: Color
    let rosa: Color
    let sulRosa: Color
    let ombra: Color
    let barra: Color

    static let sugoiLight = Palette(
        fondo: Color(esadecimale: 0xECEFF2),
        puntini: Color(esadecimale: 0xCFD7DD),
        tasto: Color(esadecimale: 0xFFFFFF),
        tastoSpeciale: Color(esadecimale: 0xDFF4F2),
        testo: Color(esadecimale: 0x22282E),
        testoSecondario: Color(esadecimale: 0x5F6B75),
        acqua: Color(esadecimale: 0x39C5BB),
        acquaChiaro: Color(esadecimale: 0xB2E8E3),
        rosa: Color(esadecimale: 0xE12885),
        sulRosa: Color(esadecimale: 0xFFFFFF),
        ombra: Color(esadecimale: 0x39C5BB).opacity(0.55),
        barra: Color(esadecimale: 0xFFFFFF)
    )

    static let sugoiDark = Palette(
        fondo: Color(esadecimale: 0x0F1B21),
        puntini: Color(esadecimale: 0x22363F),
        tasto: Color(esadecimale: 0x1A2A31),
        tastoSpeciale: Color(esadecimale: 0x1D3B3E),
        testo: Color(esadecimale: 0xECEFF2),
        testoSecondario: Color(esadecimale: 0x9AA8B2),
        acqua: Color(esadecimale: 0x7FE3DA),
        acquaChiaro: Color(esadecimale: 0x1D3B3E),
        rosa: Color(esadecimale: 0xFF5FA8),
        sulRosa: Color(esadecimale: 0x0F1B21),
        ombra: Color(esadecimale: 0x39C5BB).opacity(0.45),
        barra: Color(esadecimale: 0x1A2A31)
    )
}

/// La skin scelta: automatica segue il tema chiaro o scuro dell'iPhone.
enum Skin: String, CaseIterable, Identifiable {
    case automatica, sugoiLight, sugoiDark

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .automatica: return "Automatica"
        case .sugoiLight: return "SugoiLight"
        case .sugoiDark: return "SugoiDark"
        }
    }

    func palette(_ schema: ColorScheme) -> Palette {
        switch self {
        case .sugoiLight: return .sugoiLight
        case .sugoiDark: return .sugoiDark
        case .automatica: return schema == .dark ? .sugoiDark : .sugoiLight
        }
    }
}

/// Come mostrare il giapponese nei suggerimenti.
enum Modalita: Int, CaseIterable, Identifiable {
    case romaji, kana, kanji

    var id: Int { rawValue }

    /// Scritta nel pallino della tastiera
    var pallino: String {
        switch self {
        case .romaji: return "ro"
        case .kana: return "か"
        case .kanji: return "漢"
        }
    }

    var nome: String {
        switch self {
        case .romaji: return "Romaji"
        case .kana: return "Hiragana e katakana"
        case .kanji: return "Kanji e kana"
        }
    }

    var esempio: String {
        switch self {
        case .romaji: return "gatto → neko"
        case .kana: return "gatto → ねこ"
        case .kanji: return "gatto → 猫 ねこ"
        }
    }
}

extension Color {
    init(esadecimale: UInt32) {
        self.init(
            red: Double((esadecimale >> 16) & 0xFF) / 255,
            green: Double((esadecimale >> 8) & 0xFF) / 255,
            blue: Double(esadecimale & 0xFF) / 255
        )
    }
}

/// Retino a puntini dello sfondo, come sul sito
struct Retino: View {
    let colore: Color

    var body: some View {
        Canvas { contesto, dimensioni in
            let passo: CGFloat = 14
            var y: CGFloat = 0
            var riga = 0
            while y < dimensioni.height + passo {
                var x: CGFloat = riga.isMultiple(of: 2) ? 0 : passo / 2
                while x < dimensioni.width + passo {
                    contesto.fill(Path(ellipseIn: CGRect(x: x - 1.2, y: y - 1.2, width: 2.4, height: 2.4)), with: .color(colore))
                    x += passo
                }
                y += passo
                riga += 1
            }
        }
        .allowsHitTesting(false)
    }
}

/// Righe diagonali delle fasce, come le barre delle finestre del sito
struct RigheDiagonali: View {
    let fondo: Color
    let righe: Color

    var body: some View {
        Canvas { contesto, dimensioni in
            contesto.fill(Path(CGRect(origin: .zero, size: dimensioni)), with: .color(fondo))
            let h = dimensioni.height
            var x: CGFloat = -h
            while x < dimensioni.width + h {
                var riga = Path()
                riga.move(to: CGPoint(x: x, y: h))
                riga.addLine(to: CGPoint(x: x + 6, y: h))
                riga.addLine(to: CGPoint(x: x + 6 + h, y: 0))
                riga.addLine(to: CGPoint(x: x + h, y: 0))
                riga.closeSubpath()
                contesto.fill(riga, with: .color(righe))
                x += 12
            }
        }
        .allowsHitTesting(false)
    }
}
