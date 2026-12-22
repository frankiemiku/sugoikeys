import XCTest
@testable import SugoiCore

final class ScorrimentoTests: XCTestCase {
    func testCaricato() {
        XCTAssertGreaterThan(scorrimento.quante, 50_000)
    }

    func testTastiera() {
        XCTAssertEqual(tastieraIPhone11.centri.count, 26)
        XCTAssertNil(Scorrimento.Tastiera(tasti: Disposizione.tasti(livello: .numeri, larghezza: 414, altezza: 228, globo: false)),
                     "sui numeri non si scrive trascinando")
    }

    func testRicampiona() {
        let linea = [Punto(x: 0, y: 0), Punto(x: 10, y: 0)]
        let punti = Scorrimento.ricampiona(linea, 11)
        XCTAssertEqual(punti.count, 11)
        for (i, p) in punti.enumerated() {
            XCTAssertEqual(p.x, Double(i), accuracy: 1e-9)
        }
        XCTAssertEqual(Scorrimento.ricampiona([Punto(x: 3, y: 4)], 5), Array(repeating: Punto(x: 3, y: 4), count: 5))
        XCTAssertEqual(Scorrimento.ricampiona([Punto(x: 1, y: 1), Punto(x: 1, y: 1)], 3).count, 3)
        XCTAssertTrue(Scorrimento.ricampiona([], 5).isEmpty)
    }

    func testTracceVuoteOStrane() {
        XCTAssertEqual(scorrimento.indovina(traccia: [], tastiera: tastieraIPhone11), [])
        XCTAssertEqual(scorrimento.indovina(traccia: [centro("g")], tastiera: tastieraIPhone11), [])
        XCTAssertEqual(scorrimento.indovina(traccia: [centro("g"), centro("g")], tastiera: tastieraIPhone11), [])
        // Fuori dalla tastiera: nessuna lettera vicina
        XCTAssertEqual(scorrimento.indovina(traccia: [Punto(x: -500, y: -500), Punto(x: -400, y: -500)], tastiera: tastieraIPhone11), [])
    }

    /// Passando esattamente sui tasti, la parola giusta è la prima
    func testTracciaPerfetta() {
        var casuale = Casuale(seme: 1)
        var giuste = 0
        for parola in paroleComuni {
            let traccia = tracciaFinta(parola, rumore: 0, casuale: &casuale)
            let indovinate = scorrimento.indovina(traccia: traccia, tastiera: tastieraIPhone11)
            if indovinate.first == parola { giuste += 1 } else { print("perfetta:", parola, "→", indovinate) }
        }
        XCTAssertGreaterThanOrEqual(Double(giuste) / Double(paroleComuni.count), 0.95)
    }

    /// Con un dito vero, un po' impreciso: la giusta è quasi sempre prima, e comunque tra le prime tre
    func testTracciaImprecisa() {
        var casuale = Casuale(seme: 42)
        var prime = 0, trePrime = 0, prove = 0
        for _ in 0..<3 {
            for parola in paroleComuni {
                let traccia = tracciaFinta(parola, rumore: 0.18, casuale: &casuale)
                let indovinate = scorrimento.indovina(traccia: traccia, tastiera: tastieraIPhone11)
                prove += 1
                if indovinate.first == parola { prime += 1 }
                if indovinate.contains(parola) { trePrime += 1 }
            }
        }
        print("scorrimento: \(prime)/\(prove) al primo colpo, \(trePrime)/\(prove) tra le prime tre")
        XCTAssertGreaterThanOrEqual(Double(prime) / Double(prove), 0.85)
        XCTAssertGreaterThanOrEqual(Double(trePrime) / Double(prove), 0.95)
    }

    func testAccentiEDoppie() {
        var casuale = Casuale(seme: 3)
        for parola in ["perché", "città", "caffè", "gatto", "bello", "papà"] {
            let indovinate = scorrimento.indovina(traccia: tracciaFinta(parola, rumore: 0, casuale: &casuale), tastiera: tastieraIPhone11)
            XCTAssertTrue(indovinate.contains(parola), "\(parola) → \(indovinate)")
        }
    }

    func testRisultatiSenzaDoppioni() {
        var casuale = Casuale(seme: 9)
        for parola in paroleComuni.prefix(30) {
            let indovinate = scorrimento.indovina(traccia: tracciaFinta(parola, rumore: 0.2, casuale: &casuale), tastiera: tastieraIPhone11, quante: 5)
            XCTAssertEqual(Set(indovinate).count, indovinate.count)
            XCTAssertLessThanOrEqual(indovinate.count, 5)
        }
    }

    /// Funziona anche su un telefono più stretto
    func testAltreMisure() {
        let tasti = Disposizione.tasti(livello: .lettere, larghezza: 375, altezza: 216, globo: true)
        let tastiera = Scorrimento.Tastiera(tasti: tasti)!
        let parola = "ciao"
        let traccia = Scorrimento.ricampiona(parola.map { tastiera.centri[Int(Scorrimento.numero(String($0))!)] }, 40)
        XCTAssertEqual(scorrimento.indovina(traccia: traccia, tastiera: tastiera).first, parola)
    }

    /// Deve essere istantaneo: sotto i 15 millisecondi per parola
    func testVeloce() {
        var casuale = Casuale(seme: 5)
        let tracce = paroleComuni.map { tracciaFinta($0, rumore: 0.18, casuale: &casuale) }
        let inizio = Date()
        for traccia in tracce { _ = scorrimento.indovina(traccia: traccia, tastiera: tastieraIPhone11) }
        let perParola = Date().timeIntervalSince(inizio) / Double(tracce.count)
        print(String(format: "scorrimento: %.2f ms per parola", perParola * 1000))
        XCTAssertLessThan(perParola, 0.015)
    }
}
