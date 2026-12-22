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
