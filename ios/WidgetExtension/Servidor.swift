import Foundation
import os

/// Para ver no Console do Mac: subsystem `com.jedhai.bmoApp.widget`.
let registro = Logger(subsystem: "com.jedhai.bmoApp.widget", category: "widgets")

/// Conversa com o bmo-server. A extensão não tem tela de perfil, então o
/// endereço e o usuário vão fixos aqui.
enum Servidor {
    enum Falha: Error {
        case semResposta
        /// O servidor respondeu com erro; `motivo` é o campo `error` do corpo.
        case recusou(codigo: Int, motivo: String?)
    }

    private static let base = "https://jedhais-mac-mini.taild5baed.ts.net"
    private static let usuario = "1"

    static func buscar(_ caminho: String) async throws -> Data {
        try await chamar("GET", caminho, limite: 10)
    }

    /// Comando sem corpo. O limite é curto porque alguém está esperando o
    /// efeito do toque, e a extensão tem pouco tempo para rodar.
    static func enviar(_ caminho: String) async throws {
        _ = try await chamar("POST", caminho, limite: 5)
    }

    /// Prepara um nome digitado por gente para entrar no endereço.
    static func trecho(_ nome: String) -> String {
        let permitidos = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))
        return nome.addingPercentEncoding(withAllowedCharacters: permitidos) ?? nome
    }

    private static func chamar(_ metodo: String, _ caminho: String, limite: TimeInterval) async throws -> Data {
        guard let url = URL(string: base + caminho) else { throw Falha.semResposta }
        var pedido = URLRequest(url: url, timeoutInterval: limite)
        pedido.httpMethod = metodo
        pedido.setValue(usuario, forHTTPHeaderField: "X-User-Id")

        let (corpo, resposta) = try await URLSession.shared.data(for: pedido)
        guard let http = resposta as? HTTPURLResponse else { throw Falha.semResposta }
        registro.info("\(metodo, privacy: .public) \(caminho, privacy: .public): HTTP \(http.statusCode)")
        guard (200...299).contains(http.statusCode) else {
            let erro = try? JSONDecoder().decode(CorpoDeErro.self, from: corpo)
            throw Falha.recusou(codigo: http.statusCode, motivo: erro?.error)
        }
        return corpo
    }

    private struct CorpoDeErro: Decodable {
        let error: String
    }
}
