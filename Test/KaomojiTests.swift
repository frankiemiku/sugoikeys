import XCTest
@testable import SugoiCore

/// Le kaomoji non devono rompere niente: né la barra, né ⌫, né la parola da tradurre.
final class KaomojiTests: XCTestCase {
    private var tutte: [String] { Kaomoji.categorie.flatMap(\.lista) }

    func testCategorieRichieste() {
        let nomi = Kaomoji.categorie.map(\.id)
        XCTAssertEqual(nomi, ["amore", "triste", "arrabbiato", "kawaii", "animali"])
        for categoria in Kaomoji.categorie {
            XCTAssertGreaterThanOrEqual(categoria.lista.count, 10, categoria.id)
            XCTAssertEqual(Set(categoria.lista).count, categoria.lista.count, "doppioni in \(categoria.id)")
        }
        XCTAssertEqual(Set(nomi).count, nomi.count)
    }

    func testAnimaliCiSonoTutti() {
        let animali = Kaomoji.categorie.first { $0.id == "animali" }!.lista
        XCTAssertTrue(animali.contains { $0.contains("ᐢ") }, "coniglio")
        XCTAssertTrue(animali.contains { $0.contains("^=") || $0.contains("ↀ") }, "gatto")
        XCTAssertTrue(animali.contains { $0.contains("ʕ") }, "orsacchiotto")
    }

    func testUnaRigaSolaCorte() {
        for k in tutte {
            XCTAssertFalse(k.contains { $0.isWhitespace || $0.isNewline }, "spazi o a capo in \(k)")
            XCTAssertTrue((3...14).contains(k.count), "lunghezza strana: \(k)")
        }
    }

    /// Ogni carattere è un solo codice Unicode: ⌫ ne cancella esattamente uno alla volta,
    /// e il conto dei caratteri della tastiera è uguale a quello dell'app
    func testNienteSegniAttaccati() {
        for k in tutte {
            for carattere in k {
                XCTAssertEqual(carattere.unicodeScalars.count, 1, "\(k): '\(carattere)' è fatto di più pezzi")
            }
            for scalare in k.unicodeScalars {
                let categoria = scalare.properties.generalCategory
                XCTAssertFalse([.nonspacingMark, .spacingMark, .enclosingMark, .format, .control,
                                .spaceSeparator, .lineSeparator, .paragraphSeparator].contains(categoria),
                               "\(k): U+\(String(scalare.value, radix: 16)) \(categoria)")
                XCTAssertFalse(scalare.properties.isGraphemeExtend, "\(k): U+\(String(scalare.value, radix: 16)) si attacca")
                XCTAssertFalse(scalare.properties.isEmojiPresentation, "\(k): U+\(String(scalare.value, radix: 16)) diventa emoji")
            }
        }
    }

    /// Niente scritture da destra a sinistra (arabo, ebraico): sposterebbero il cursore in modo strano
    func testNienteDestraSinistra() {
        let vietati: [ClosedRange<UInt32>] = [0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF, 0x200E...0x200F, 0x202A...0x202E, 0x2066...0x2069]
        for k in tutte {
            for scalare in k.unicodeScalars {
                XCTAssertFalse(vietati.contains { $0.contains(scalare.value) }, "\(k): U+\(String(scalare.value, radix: 16))")
            }
        }
    }

    /// Dopo una kaomoji non c'è una parola da tradurre, nemmeno se è attaccata al testo
    func testNonDiventaUnaParola() {
        for k in tutte {
            XCTAssertEqual(Testo.ultimaParola(in: k), "", k)
            XCTAssertEqual(Testo.ultimaParola(in: "ciao" + k), "", k)
            XCTAssertFalse(Testo.latina(k.last!), "\(k) finisce con una lettera")
            XCTAssertFalse(Testo.doppioSpazioDiventaPunto(k + " "), "\(k) + doppio spazio")
        }
    }

    /// Una kaomoji appena scritta si cancella tutta con un ⌫, e solo lei
    func testCancellazione() {
        for k in tutte {
            let testo = "ciao " + k
            let quanti = Testo.daCancellare(testo: testo, blocco: k)
            XCTAssertEqual(String(testo.dropLast(quanti)), "ciao ", k)
        }
    }
}
