import Foundation

/// Uma resposta do servidor, nova ou a última que chegou.
struct Leitura<Resposta: Decodable> {
    let resposta: Resposta?
    /// O que escrever no widget quando o servidor não respondeu agora.
    let aviso: String?

    var semResposta: Bool { aviso != nil }
}

/// O que os widgets lembram entre uma atualização e outra. O iPhone encerra a
/// extensão quando quer, então isto fica gravado, e não só na memória.
enum Memoria {
    private static let gaveta = UserDefaults.standard

    /// Pergunta ao servidor; se ele não responder, devolve a última resposta.
    static func ler<Resposta: Decodable>(_ caminho: String) async -> Leitura<Resposta> {
        do {
            let corpo = try await Servidor.buscar(caminho)
            let resposta = try JSONDecoder().decode(Resposta.self, from: corpo)
            gaveta.set(corpo, forKey: "resposta:\(caminho)")
            gaveta.set(Date(), forKey: "hora:\(caminho)")
            return Leitura(resposta: resposta, aviso: nil)
        } catch {
            registro.error("\(caminho, privacy: .public): \(String(describing: error), privacy: .public)")
            return ultima(caminho)
        }
    }

    private static func ultima<Resposta: Decodable>(_ caminho: String) -> Leitura<Resposta> {
        guard let corpo = gaveta.data(forKey: "resposta:\(caminho)"),
              let hora = gaveta.object(forKey: "hora:\(caminho)") as? Date,
              let resposta = try? JSONDecoder().decode(Resposta.self, from: corpo)
        else { return Leitura(resposta: nil, aviso: "Sem resposta do servidor") }
        return Leitura(resposta: resposta, aviso: "Sem resposta desde \(horaCurta(hora))")
    }

    // MARK: - Recados do toque para o widget

    /// Deixa um recado curto, como "Sala não respondeu", para a próxima versão.
    static func deixarRecado(_ texto: String, para widget: String) {
        gaveta.set(texto, forKey: "recado:\(widget)")
    }

    /// Lê o recado e apaga: ele aparece uma vez só.
    static func tirarRecado(de widget: String) -> String? {
        defer { gaveta.removeObject(forKey: "recado:\(widget)") }
        return gaveta.string(forKey: "recado:\(widget)")
    }

    static var pedidoDeLuz: PedidoDeLuz? {
        get { gaveta.data(forKey: "pedidoDeLuz").flatMap { try? JSONDecoder().decode(PedidoDeLuz.self, from: $0) } }
        set { gaveta.set(try? JSONEncoder().encode(newValue), forKey: "pedidoDeLuz") }
    }

    private static func horaCurta(_ data: Date) -> String {
        let partes = Calendar.current.dateComponents([.hour, .minute], from: data)
        return String(format: "%d:%02d", partes.hour ?? 0, partes.minute ?? 0)
    }
}
