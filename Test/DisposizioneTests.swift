import XCTest
@testable import SugoiCore

final class DisposizioneTests: XCTestCase {
    /// iPhone SE, mini, 11, 15, Pro Max, e il telefono girato
    private let larghezze: [Double] = [320, 375, 390, 393, 414, 428, 430, 667, 932]
    private let altezze: [Double] = [200, 216, 228, 260]
    private let livelli: [Livello] = [.lettere, .numeri, .simboli]

    private func ogniTastiera(_ prova: ([Tasto], Double, Double, Livello, Bool) -> Void) {
        for l in larghezze { for a in altezze { for livello in livelli { for globo in [false, true] {
            prova(Disposizione.tasti(livello: livello, larghezza: l, altezza: a, globo: globo), l, a, livello, globo)
        } } } }
    }

    func testTuttiDentroESenzaSovrapporsi() {
        ogniTastiera { tasti, l, a, livello, globo in
            for (i, t) in tasti.enumerated() {
                let r = t.riquadro
                XCTAssertGreaterThan(r.larghezza, 0)
                XCTAssertGreaterThanOrEqual(r.x, -0.001, "\(t.tipo) \(l)")
                XCTAssertLessThanOrEqual(r.x + r.larghezza, l + 0.001, "\(t.tipo) \(l)")
                XCTAssertLessThanOrEqual(r.y + r.altezza, a + 0.001)
                for altro in tasti[(i + 1)...] {
                    let s = altro.riquadro
                    let sovrapposti = r.x < s.x + s.larghezza - 0.001 && s.x < r.x + r.larghezza - 0.001
                        && r.y < s.y + s.altezza - 0.001 && s.y < r.y + r.altezza - 0.001
                    XCTAssertFalse(sovrapposti, "\(t.tipo) e \(altro.tipo) a \(l)×\(a) \(livello)")
                }
            }
        }
    }

    func testTastiGiusti() {
        ogniTastiera { tasti, l, _, livello, globo in
            let caratteri = tasti.compactMap { t -> String? in
                if case .carattere(let c) = t.tipo { return c } else { return nil }
            }
            XCTAssertEqual(caratteri, Disposizione.righe(livello).flatMap { $0 })
            XCTAssertEqual(tasti.filter { $0.tipo == .globo }.count, globo ? 1 : 0)
            for tipo: TipoTasto in [.cancella, .kaomoji, .spazio, .invio] {
                XCTAssertEqual(tasti.filter { $0.tipo == tipo }.count, 1, "\(tipo)")
            }
            XCTAssertEqual(tasti.filter { $0.tipo == .maiuscole }.count, livello == .lettere ? 1 : 0)
            let spazio = tasti.first { $0.tipo == .spazio }!
            XCTAssertGreaterThan(spazio.riquadro.larghezza, l * 0.3, "lo spazio è il tasto più largo")
        }
    }

    /// Toccando il centro di un tasto si prende proprio quel tasto
    func testCentroDiOgniTasto() {
        ogniTastiera { tasti, _, _, _, _ in
            for (i, t) in tasti.enumerated() {
                XCTAssertEqual(Disposizione.indice(in: tasti, a: t.riquadro.centro), i)
            }
        }
    }

    /// Ovunque tocchi, anche negli spazi vuoti e nei margini, prendi il tasto più vicino
    func testOgniPuntoHaUnTasto() {
        let tasti = Disposizione.tasti(livello: .lettere, larghezza: 414, altezza: 228, globo: false)
        var y = 0.0
        while y < 228 {
            var x = 0.0
            while x < 414 {
                let i = Disposizione.indice(in: tasti, a: Punto(x: x, y: y))
                XCTAssertNotNil(i)
                if let i {
                    // Il tasto scelto è sempre il più vicino
                    let d = tasti[i].riquadro.distanza(da: Punto(x: x, y: y))
                    XCTAssertTrue(tasti.allSatisfy { $0.riquadro.distanza(da: Punto(x: x, y: y)) >= d - 0.0001 })
                }
                x += 7
            }
            y += 7
        }
        // Sul bordo sinistro della seconda riga vale la "a"
        let a = Disposizione.indice(in: tasti, a: Punto(x: 1, y: 6 + 55.5 * 1.5))!
        XCTAssertEqual(tasti[a].tipo, .carattere("a"))
    }

    func testDimensioniImpossibili() {
        XCTAssertTrue(Disposizione.tasti(livello: .lettere, larghezza: 0, altezza: 0, globo: true).isEmpty)
        XCTAssertNil(Disposizione.indice(in: [], a: Punto(x: 0, y: 0)))
    }
}
