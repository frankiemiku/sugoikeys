import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(\.colorScheme) private var schema
    @Environment(\.openURL) private var apri
    @State private var prova = ""

    var body: some View {
        let colori = Skin.automatica.palette(schema)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SugoiKeys").font(.system(size: 28, weight: .heavy)).foregroundStyle(colori.testo)
                    Text("Scrivi in italiano, impara il giapponese (•ω•)ノ")
                        .font(.system(size: 15)).foregroundStyle(colori.rosa)
                }
                .padding(.top, 8)

                Finestra(numero: "01", titolo: "ATTIVA LA TASTIERA", giapponese: "設定", colori: colori) {
                    Passo(numero: 1, testo: "Tocca il bottone qui sotto per aprire le Impostazioni.", colori: colori)
                    Passo(numero: 2, testo: "Vai su Tastiere e accendi SugoiKeys.", colori: colori)
                    Passo(numero: 3, testo: "Mentre scrivi, tieni premuto il globo e scegli SugoiKeys.", colori: colori)
                    Text("Non accendere \"Consenti accesso completo\": non serve, e la tastiera non lo chiede.")
                        .font(.system(size: 13)).foregroundStyle(colori.testoSecondario)
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { apri(url) }
                    } label: {
                        Text("Apri Impostazioni")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(colori.sulRosa)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 5).fill(colori.rosa).shadow(color: colori.ombra, radius: 0, x: 3, y: 3))
                    }
                    .buttonStyle(.plain)
                }

                Finestra(numero: "02", titolo: "PROVALA", giapponese: "練習", colori: colori) {
                    Text("Scrivi una parola, per esempio \"gatto\": nella barra in alto compare 猫. Tocca il pallino rosa per passare da romaji a kana a kanji. Puoi anche scrivere trascinando il dito sulle lettere, e col tasto (^ω^) ci sono le kaomoji.")
                        .font(.system(size: 14)).foregroundStyle(colori.testo)
                    TextField("Scrivi qui…", text: $prova, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 5).fill(colori.fondo))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(colori.acqua, lineWidth: 1.5))
                        .foregroundStyle(colori.testo)
                }

                Finestra(numero: "03", titolo: "PRIVACY", giapponese: "安全", colori: colori) {
                    Punto("Niente accesso completo: iOS non dà alla tastiera né internet né altri spazi del telefono.", colori: colori)
                    Punto("Il dizionario sta dentro l'app. Le traduzioni si cercano solo sull'iPhone.", colori: colori)
                    Punto("Nessun dato raccolto, nessun tracciamento, nessuna pubblicità, nessun account.", colori: colori)
                    Punto("Le uniche cose salvate sono la scrittura e la skin che scegli.", colori: colori)
                    Punto("Il codice è aperto: chiunque può controllarlo su GitHub.", colori: colori)
                }

                Finestra(numero: "04", titolo: "SKIN", giapponese: "スキン", colori: colori) {
                    HStack(spacing: 12) {
                        AnteprimaSkin(nome: "SugoiLight", colori: .sugoiLight)
                        AnteprimaSkin(nome: "SugoiDark", colori: .sugoiDark)
                    }
                    Text("Si sceglie dalla rotellina nella tastiera. L'app e la tastiera non si scambiano dati, apposta: così la tastiera resta chiusa in sé.")
                        .font(.system(size: 13)).foregroundStyle(colori.testoSecondario)
                }

                Finestra(numero: "05", titolo: "CREDITI", giapponese: "謝辞", colori: colori) {
                    Text("Le traduzioni vengono da Wiktionary (estratte da kaikki.org), le parole per lo scorrimento da FrequencyWords di Hermit Dave (OpenSubtitles), con licenza CC BY-SA. Grazie mille a chi le ha scritte, arigatou!")
                        .font(.system(size: 13)).foregroundStyle(colori.testoSecondario)
                }

                HStack(spacing: 4) {
                    Text("fatto da Frankie ・")
                    Link("frankiemiku.github.io", destination: URL(string: "https://frankiemiku.github.io/")!)
                        .underline()
                        .foregroundStyle(colori.rosa)
                }
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(colori.testoSecondario)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
            }
            .padding(16)
        }
        .background(
            ZStack {
                colori.fondo
                Retino(colore: colori.puntini)
            }
            .ignoresSafeArea()
        )
    }
}

/// Un riquadro come le finestre del sito: fascia a righe, numero rosa, tre pallini
private struct Finestra<Contenuto: View>: View {
    let numero: String
    let titolo: String
    let giapponese: String
    let colori: Palette
    @ViewBuilder let contenuto: () -> Contenuto

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(numero)
                    .font(.system(size: 12, weight: .heavy, design: .monospaced))
                    .foregroundStyle(colori.sulRosa)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(colori.rosa)
                Text(titolo).font(.system(size: 13, weight: .heavy)).foregroundStyle(Color(esadecimale: 0x22282E))
                Text(giapponese).font(.system(size: 12)).foregroundStyle(Color(esadecimale: 0x0F756E))
                Spacer()
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { _ in Circle().fill(Color.white).frame(width: 7, height: 7) }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(RigheDiagonali(fondo: Color(esadecimale: 0x39C5BB), righe: Color(esadecimale: 0x5FD3CA)))

            VStack(alignment: .leading, spacing: 10, content: contenuto)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(colori.tasto)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .background(RoundedRectangle(cornerRadius: 6).fill(colori.ombra).offset(x: 4, y: 4))
    }
}

private struct Passo: View {
    let numero: Int
    let testo: String
    let colori: Palette

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(numero)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(colori.sulRosa)
                .frame(width: 22, height: 22)
                .background(Circle().fill(colori.rosa))
            Text(testo).font(.system(size: 15)).foregroundStyle(colori.testo)
        }
    }
}

private struct Punto: View {
    let testo: String
    let colori: Palette

    init(_ testo: String, colori: Palette) {
        self.testo = testo
        self.colori = colori
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("・").font(.system(size: 14, weight: .bold)).foregroundStyle(colori.rosa)
            Text(testo).font(.system(size: 14)).foregroundStyle(colori.testo)
        }
    }
}

/// Una mini tastiera disegnata con i colori della skin
private struct AnteprimaSkin: View {
    let nome: String
    let colori: Palette

    var body: some View {
        VStack(spacing: 6) {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Circle().fill(colori.rosa).frame(width: 14, height: 14)
                    Text("猫").font(.system(size: 13, weight: .bold)).foregroundStyle(colori.rosa)
                    Spacer()
                }
                .padding(.horizontal, 6)
                .frame(height: 22)
                .background(colori.barra)
                ForEach(0..<3, id: \.self) { _ in
                    HStack(spacing: 3) {
                        ForEach(0..<6, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(colori.tasto)
                                .shadow(color: colori.ombra, radius: 0, x: 0, y: 1.5)
                                .frame(height: 14)
                        }
                    }
                    .padding(.horizontal, 5)
                }
                Spacer(minLength: 0)
            }
            .frame(height: 96)
            .background(ZStack { colori.fondo; Retino(colore: colori.puntini) })
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(colori.acqua, lineWidth: 1.5))
            Text(nome).font(.system(size: 13, weight: .bold)).foregroundStyle(colori.testo)
        }
        .frame(maxWidth: .infinity)
    }
}
