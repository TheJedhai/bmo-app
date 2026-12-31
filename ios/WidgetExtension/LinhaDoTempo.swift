import Foundation
import WidgetKit

/// Monta as versões que o widget prepara de uma vez: o céu anda, os bichos
/// trocam de pose e o recado some, tudo sem consultar o servidor.
enum LinhaDoTempo {
    /// Quanto tempo um recado de erro fica na tela.
    private static let duracaoDoRecado: TimeInterval = 30

    static func montar<Versao: TimelineEntry>(
        de agora: Date,
        recado: String?,
        aviso: String?,
        extras: [Date] = [],
        limite: Date? = nil,
        atualizarEm proxima: Date,
        versao: (_ data: Date, _ aviso: String?) -> Versao
    ) -> Timeline<Versao> {
        let fimDoRecado = agora.addingTimeInterval(duracaoDoRecado)
        let instantes = Relogio.instantes(
            de: agora,
            extras: recado == nil ? extras : extras + [fimDoRecado],
            limite: limite
        )
        let versoes = instantes.map { data in
            versao(data, data < fimDoRecado ? recado ?? aviso : aviso)
        }
        return Timeline(entries: versoes, policy: .after(proxima))
    }
}
