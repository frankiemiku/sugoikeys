import SwiftUI

extension View {
    /// Liquid glass su iOS 26 e successivi; prima, un fondo pieno col colore dato.
    @ViewBuilder
    func vetro<Forma: Shape>(in forma: Forma, tinta: Color? = nil, interattivo: Bool = false, altrimenti fondo: Color) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(Self.vetro(tinta: tinta, interattivo: interattivo), in: forma)
        } else {
            self.background(forma.fill(fondo))
        }
        #else
        self.background(forma.fill(fondo))
        #endif
    }

    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    private static func vetro(tinta: Color?, interattivo: Bool) -> Glass {
        var vetro = Glass.regular
        if let tinta { vetro = vetro.tint(tinta) }
        if interattivo { vetro = vetro.interactive() }
        return vetro
    }
    #endif
}
