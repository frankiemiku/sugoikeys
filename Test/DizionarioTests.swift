import XCTest
@testable import SugoiCore

final class DizionarioTests: XCTestCase {
    private func scritture(_ parola: String) -> [String] {
        dizionario.cerca(parola).voci.map(\.scrittura)
    }

    func testCaricato() {
        XCTAssertGreaterThan(dizionario.quanteParole, 20_000)
    }

    func testParoleDiTuttiIGiorni() {
        XCTAssertEqual(scritture("gatto").first, "猫", "la parola base prima di 家猫")
        XCTAssertFalse(scritture("gatto").contains("猫ま"), "parola antica")
        XCTAssertTrue(scritture("acqua").contains("水"))
        XCTAssertTrue(scritture("scuola").contains("学校"))
        XCTAssertEqual(dizionario.cerca("ciao").voci.first?.kana, "こんにちは")
        XCTAssertTrue(dizionario.cerca("ciao").esatta)
    }

    func testMaiuscoleFormeEAccenti() {
        XCTAssertTrue(scritture("Gatto").contains("猫"), "maiuscola")
        XCTAssertTrue(scritture("gatti").contains("猫"), "plurale, da forme.tsv")
        XCTAssertFalse(dizionario.cerca("perche").voci.isEmpty, "senza accento")
    }

    func testCompletamentoSenzaDoppioni() {
        for inizio in ["cioccolat", "gat", "mang", "ca"] {
            let risultato = dizionario.cerca(inizio)
            let tutte = risultato.voci.map(\.scrittura)
            XCTAssertEqual(Set(tutte).count, tutte.count, "doppioni per \(inizio): \(tutte)")
        }
        let cioccolata = dizionario.cerca("cioccolat")
        XCTAssertFalse(cioccolata.esatta)
        XCTAssertEqual(cioccolata.voci.filter { $0.scrittura == "チョコレート" }.count, 1)
    }

    func testParoleSconosciute() {
        XCTAssertTrue(dizionario.cerca("").voci.isEmpty)
        XCTAssertTrue(dizionario.cerca("x").voci.isEmpty, "una lettera sola non si completa")
        XCTAssertTrue(dizionario.cerca("qzxqzx").voci.isEmpty)
    }

    /// Le particelle si scrivono は へ を, anche se si leggono wa e o
    func testParticelle() {
        XCTAssertEqual(dizionario.cerca("buonasera").voci.first?.kana, "こんばんは")
        let righe = try! String(contentsOf: cartellaDati.appendingPathComponent("dizionario.tsv"), encoding: .utf8)
        for riga in righe.split(separator: "\n") {
            let campi = riga.split(separator: "\t", omittingEmptySubsequences: false)
            if campi.count == 4, campi[3].hasSuffix(" wa") {
                XCTAssertTrue(campi[2].hasSuffix("は"), String(riga))
            }
        }
    }

    /// Il file è pulito: quattro campi pieni (o uno solo, per gli articoli), kana solo kana,
    /// romaji solo lettere latine e senza accenti di tono
    func testFileDizionario() throws {
        let righe = try String(contentsOf: cartellaDati.appendingPathComponent("dizionario.tsv"), encoding: .utf8)
        var quante = 0
        for riga in righe.split(separator: "\n") {
            let campi = riga.split(separator: "\t", omittingEmptySubsequences: false)
            XCTAssertTrue(campi.count == 4 || campi.count == 1, String(riga))
            guard campi.count == 4 else { continue }
            XCTAssertFalse(campi.contains { $0.isEmpty }, String(riga))
            // ｗｗｗ e ｕｗｕ sono lettere larghe, come si scrivono in giapponese
            XCTAssertTrue(campi[2].unicodeScalars.allSatisfy { (0x3040...0x30FF).contains($0.value) || (0xFF41...0xFF5A).contains($0.value) || $0 == " " }, "kana: \(riga)")
            XCTAssertTrue(campi[3].unicodeScalars.allSatisfy { $0.value < 0x250 }, "romaji: \(riga)")
            XCTAssertFalse(campi[3].contains { "áéíóúàèìòù".contains($0) }, "accento di tono: \(riga)")
            quante += 1
        }
        XCTAssertGreaterThan(quante, 40_000)
    }

    /// "come va" è una frase: 元気, non 何 + 行く
    func testFrasi() {
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "ciao come va"))?.voci.first?.scrittura, "元気")
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "ciao come va"))?.frase, "come va")
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "Ti voglio bene"))?.voci.first?.scrittura, "大好き", "con la maiuscola")
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "non vedo l'ora"))?.voci.first?.scrittura, "楽しみ", "con l'apostrofo")
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "sono d'accordo"))?.frase, "d'accordo")
        XCTAssertEqual(dizionario.cercaFrase(Testo.frasi(in: "è jirai kei"))?.voci.first?.scrittura, "地雷系")
        XCTAssertNil(dizionario.cercaFrase(Testo.frasi(in: "il gatto")), "due parole qualsiasi non sono una frase")
    }

    func testRisateEParoleWeeb() {
        for risata in ["ahah", "ahahahah", "haha", "AHAHAH"] {
            XCTAssertEqual(scritture(risata).first, "ｗｗｗ", risata)
        }
        XCTAssertEqual(scritture("lol").first, "ｗｗｗ")
        XCTAssertTrue(scritture("ahah").contains("草"))
        XCTAssertEqual(scritture("jirai").first, "地雷系")
        XCTAssertEqual(scritture("otaku").first, "オタク")
        XCTAssertEqual(scritture("kawaii").first, "かわいい")
        XCTAssertFalse(Dizionario.risata("aha"), "troppo corta")
        XCTAssertFalse(Dizionario.risata("hahaz"))
    }

    /// Gli articoli non si traducono, ma non sono parole sconosciute
    func testArticoli() {
        for articolo in ["il", "la", "gli", "una"] {
            let risultato = dizionario.cerca(articolo)
            XCTAssertTrue(risultato.voci.isEmpty, articolo)
            XCTAssertTrue(risultato.esatta, articolo)
        }
    }

    /// Parole di tutti i giorni: la prima traduzione è quella giusta, e niente sensi volgari
    func testParoleComuni() {
        XCTAssertEqual(scritture("così").first, "そう")
        XCTAssertEqual(scritture("certo").first, "もちろん")
        XCTAssertEqual(scritture("tuo").first, "君の")
        XCTAssertEqual(scritture("po").first, "少し")
        XCTAssertEqual(scritture("gay"), ["ゲイ"])
        for parola in ["bambola", "uccello", "venire", "passera", "pompa", "sega"] {
            XCTAssertFalse(scritture(parola).contains { ["まんこ", "おまんこ", "ちんちん", "ちんぽ", "射精する", "フェラ", "手淫"].contains($0) }, parola)
        }
    }

    func testVeloce() {
        let parole = ["g", "ga", "gat", "gatt", "gatto", "ciao", "perche", "cioccolato", "qzx", "mangiavo"]
        let inizio = Date()
        for _ in 0..<1000 { for p in parole { _ = dizionario.cerca(p) } }
        let perRicerca = Date().timeIntervalSince(inizio) / 10_000
        XCTAssertLessThan(perRicerca, 0.001, "una ricerca deve stare sotto il millisecondo")
    }
}
