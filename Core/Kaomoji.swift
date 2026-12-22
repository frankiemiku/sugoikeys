/// Kaomoji semplici, su una riga sola.
/// Regole (controllate dai test): niente spazi, niente segni che si attaccano alla lettera prima,
/// niente scritture da destra a sinistra, e non finiscono con una lettera latina.
enum Kaomoji {
    struct Categoria: Identifiable, Equatable {
        let id: String
        let nome: String
        let lista: [String]
    }

    static let categorie: [Categoria] = [
        Categoria(id: "amore", nome: "amore", lista: [
            "(♡˙︶˙♡)", "(｡♥‿♥｡)", "(´,,•ω•,,)♡", "(*˘︶˘*)♡", "♡(｡・ω・｡)",
            "(っ˘з˘)♡", "(≧◡≦)♡", "♡＼(￣▽￣)／♡", "(*^3^)/~♡", "(｡・//ε//・｡)",
            "(´ε｀)♡", "♡(＾▽＾)♡",
        ]),
        Categoria(id: "triste", nome: "triste", lista: [
            "(╥﹏╥)", "(T_T)", "(ノ_<。)", "(´；ω；`)", "(つ﹏⊂)",
            "(；へ：)", "(｡ŏ﹏ŏ)", "(ಥ﹏ಥ)", "(〒﹏〒)", "(´・ω・`)",
            "(×_×)", "(._.)",
        ]),
        Categoria(id: "arrabbiato", nome: "arrabbiato", lista: [
            "(╬ಠ益ಠ)", "(｀Д´)", "ヽ(｀⌒´メ)ノ", "(＃`Д´)", "(`皿´＃)",
            "(≖､≖╬)", "(╯°□°)╯︵┻━┻", "(¬_¬)", "(눈_눈)", "(ノಠ益ಠ)ノ",
            "(╬￣皿￣)", "(-_-#)",
        ]),
        Categoria(id: "kawaii", nome: "kawaii", lista: [
            "(◕‿◕)", "(✿◠‿◠)", "(｡◕‿◕｡)", "(≧▽≦)", "ヾ(＾∇＾)",
            "(＾▽＾)", "(•ω•)ノ", "(*^ω^*)", "(ᵔᴥᵔ)", "☆(≧∀≦*)ノ",
            "(^_^)/", "(*≧ω≦*)",
        ]),
        Categoria(id: "animali", nome: "animali", lista: [
            "(ᐢ•ᴗ•ᐢ)", "૮(˶ᵔᵕᵔ˶)ა", "／(•ㅅ•)＼", "(=^･ω･^=)", "(^・ω・^)",
            "ฅ(^•ω•^)ฅ", "(=ↀωↀ=)", "ʕ•ᴥ•ʔ", "ʕっ•ᴥ•ʔっ", "ʕ´•ᴥ•`ʔ",
            "ʕ￫ᴥ￩ʔ", "(◕ᴥ◕)", "(・θ・)",
        ]),
    ]
}
