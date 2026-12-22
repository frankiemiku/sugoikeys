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
        XCTAssertTrue(scritture("gatto").contains("猫"))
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
            if campi[3].hasSuffix(" wa") {
                XCTAssertTrue(campi[2].hasSuffix("は"), String(riga))
            }
        }
    }

    /// Il file è pulito: quattro campi pieni, kana solo kana, romaji solo lettere latine
    func testFileDizionario() throws {
        let righe = try String(contentsOf: cartellaDati.appendingPathComponent("dizionario.tsv"), encoding: .utf8)
        var quante = 0
        for riga in righe.split(separator: "\n") {
            let campi = riga.split(separator: "\t", omittingEmptySubsequences: false)
            XCTAssertEqual(campi.count, 4, String(riga))
            guard campi.count == 4 else { continue }
            XCTAssertFalse(campi.contains { $0.isEmpty }, String(riga))
            XCTAssertTrue(campi[2].unicodeScalars.allSatisfy { (0x3040...0x30FF).contains($0.value) || $0 == " " }, "kana: \(riga)")
            XCTAssertTrue(campi[3].unicodeScalars.allSatisfy { $0.value < 0x250 }, "romaji: \(riga)")
            quante += 1
        }
        XCTAssertGreaterThan(quante, 40_000)
    }

    func testVeloce() {
        let parole = ["g", "ga", "gat", "gatt", "gatto", "ciao", "perche", "cioccolato", "qzx", "mangiavo"]
        let inizio = Date()
        for _ in 0..<1000 { for p in parole { _ = dizionario.cerca(p) } }
        let perRicerca = Date().timeIntervalSince(inizio) / 10_000
        XCTAssertLessThan(perRicerca, 0.001, "una ricerca deve stare sotto il millisecondo")
    }
}
