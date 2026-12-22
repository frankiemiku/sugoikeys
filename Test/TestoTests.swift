import XCTest
@testable import SugoiCore

final class TestoTests: XCTestCase {
    func testUltimaParola() {
        let casi: [(String, String)] = [
            ("", ""),
            ("ciao", "ciao"),
            ("Ciao", "Ciao"),
            ("ciao ", ""),
            ("ciao!", ""),
            ("bevo l'acqua", "acqua"),
            ("perché", "perché"),
            ("città", "città"),
            ("今日はciao", "ciao"),
            ("こんにちはgatto", "gatto"),
            ("猫", ""),
            ("neko ねこ", ""),
            ("(^ω^)", ""),
            ("(^ω^)ciao", "ciao"),
            ("ʕ•ᴥ•ʔ", ""),
            ("riga\ngatto", "gatto"),
            ("2gatti", "gatti"),
            ("a×b", "b"),
        ]
        for (testo, attesa) in casi {
            XCTAssertEqual(Testo.ultimaParola(in: testo), attesa, "testo: \(testo)")
        }
    }

    func testLatina() {
        for c in "aZàèéìòùñç" { XCTAssertTrue(Testo.latina(c), "\(c)") }
        for c in "ねネ猫ωДʕʔ×÷1 .'(ᴥ" { XCTAssertFalse(Testo.latina(c), "\(c)") }
    }

    func testMaiuscole() {
        XCTAssertEqual(Testo.maiuscole(dopo: "", attuale: .no), .una)
        XCTAssertEqual(Testo.maiuscole(dopo: "Ciao. ", attuale: .no), .una)
        XCTAssertEqual(Testo.maiuscole(dopo: "Davvero? ", attuale: .no), .una)
        XCTAssertEqual(Testo.maiuscole(dopo: "riga\n", attuale: .no), .una)
        XCTAssertEqual(Testo.maiuscole(dopo: "C", attuale: .una), .no)
        XCTAssertEqual(Testo.maiuscole(dopo: "ciao ", attuale: .no), .no)
        XCTAssertEqual(Testo.maiuscole(dopo: "ciao ", attuale: .una), .una, "la maiuscola accesa a mano resta")
        XCTAssertEqual(Testo.maiuscole(dopo: "qualsiasi", attuale: .blocco), .blocco)
        XCTAssertEqual(Testo.maiuscole(dopo: "3.5", attuale: .no), .no)
    }

    func testDoppioSpazio() {
        XCTAssertTrue(Testo.doppioSpazioDiventaPunto("ciao "))
        XCTAssertTrue(Testo.doppioSpazioDiventaPunto("ore 5 "))
        XCTAssertFalse(Testo.doppioSpazioDiventaPunto("ciao"))
        XCTAssertFalse(Testo.doppioSpazioDiventaPunto("ciao. "))
        XCTAssertFalse(Testo.doppioSpazioDiventaPunto("(^ω^) "))
        XCTAssertFalse(Testo.doppioSpazioDiventaPunto(" "))
        XCTAssertFalse(Testo.doppioSpazioDiventaPunto("ねこ "), "il giapponese non vuole il punto")
        XCTAssertTrue(Testo.doppioSpazioDiventaPunto("perché "))
    }

    func testSpazioPrimaDellaParolaScorsa() {
        XCTAssertFalse(Testo.serveSpazioPrima(""))
        XCTAssertFalse(Testo.serveSpazioPrima("ciao "))
        XCTAssertFalse(Testo.serveSpazioPrima("riga\n"))
        XCTAssertFalse(Testo.serveSpazioPrima("l'"))
        XCTAssertFalse(Testo.serveSpazioPrima("("))
        XCTAssertTrue(Testo.serveSpazioPrima("ciao"))
        XCTAssertTrue(Testo.serveSpazioPrima("ciao,"))
        XCTAssertTrue(Testo.serveSpazioPrima("今日は"))
        XCTAssertTrue(Testo.serveSpazioPrima("(^ω^)"))
    }

    func testConMaiuscole() {
        XCTAssertEqual(Testo.conMaiuscole("gatto", .no), "gatto")
        XCTAssertEqual(Testo.conMaiuscole("gatto", .una), "Gatto")
        XCTAssertEqual(Testo.conMaiuscole("gatto", .blocco), "GATTO")
        XCTAssertEqual(Testo.conMaiuscole("è", .una), "È")
        XCTAssertEqual(Testo.conMaiuscole("", .una), "")
    }

    func testCancellaTuttoIlBlocco() {
        XCTAssertEqual(Testo.daCancellare(testo: "ciao (^ω^)", blocco: "(^ω^)"), 5)
        XCTAssertEqual(Testo.daCancellare(testo: "ciao gatto", blocco: "gatto"), 5)
        XCTAssertEqual(Testo.daCancellare(testo: "ciao gatto ", blocco: "gatto"), 1, "dopo uno spazio si cancella lo spazio")
        XCTAssertEqual(Testo.daCancellare(testo: "ciao", blocco: nil), 1)
        XCTAssertEqual(Testo.daCancellare(testo: "", blocco: nil), 1)
        XCTAssertEqual(Testo.daCancellare(testo: "x", blocco: ""), 1)
    }

    func testFrasiDalleUltimeParole() {
        XCTAssertEqual(Testo.frasi(in: "ciao come va"), ["ciao come va", "come va"])
        XCTAssertEqual(Testo.frasi(in: "a b c d e f g"), ["c d e f g", "d e f g", "e f g", "f g"], "al massimo cinque parole")
        XCTAssertEqual(Testo.frasi(in: "come va "), [], "dopo lo spazio la frase è finita")
        XCTAssertEqual(Testo.frasi(in: "猫 come va"), ["come va"], "si ferma al giapponese")
        XCTAssertEqual(Testo.frasi(in: "ok. come va"), ["come va"], "si ferma alla punteggiatura")
        XCTAssertEqual(Testo.frasi(in: "come  va"), [], "due spazi staccano le parole")
        XCTAssertEqual(Testo.frasi(in: "va"), [])
        XCTAssertEqual(Testo.frasi(in: "sono d'accordo"), ["sono d'accordo", "d'accordo"])
    }
}
