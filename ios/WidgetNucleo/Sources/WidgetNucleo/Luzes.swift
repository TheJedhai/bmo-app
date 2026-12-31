import Foundation

/// Uma luz da casa.
struct Luz: Equatable, Decodable {
    let nome: String
    let acesa: Bool

    init(nome: String, acesa: Bool) {
        self.nome = nome
        self.acesa = acesa
    }

    init(from decoder: Decoder) throws {
        let campos = try decoder.container(keyedBy: Campos.self)
        // Sem valor padrão: um nome vazio viraria um comando para /lights//on.
        nome = try campos.decode(String.self, forKey: .nome)
        acesa = try campos.decode(String.self, forKey: .estado).uppercased() == "ON"
    }

    private enum Campos: String, CodingKey {
        case nome = "light"
        case estado = "state"
    }
}

/// Corpo de `GET /api/v1/widget/lights`.
struct RespostaLuzes: Equatable, Decodable {
    let total: Int
    let luzes: [Luz]

    init(total: Int, luzes: [Luz]) {
        self.total = total
        self.luzes = luzes
    }

    init(from decoder: Decoder) throws {
        let campos = try decoder.container(keyedBy: Campos.self)
        total = try campos.decode(Int.self, forKey: .total)
        luzes = try campos.decode([Luz].self, forKey: .luzes)
    }

    private enum Campos: String, CodingKey {
        case total = "total_count"
        case luzes = "items"
    }

    /// Põe por cima da resposta a luz que acabou de ser tocada. A lâmpada
    /// confirma alguns instantes depois do comando, então o servidor ainda pode
    /// responder com o estado antigo.
    func aplicando(_ pedido: PedidoDeLuz?, em agora: Date) -> RespostaLuzes {
        guard let pedido, pedido.vale(em: agora) else { return self }
        return RespostaLuzes(total: total, luzes: luzes.map { luz in
            luz.nome == pedido.nome ? Luz(nome: luz.nome, acesa: pedido.acesa) : luz
        })
    }
}

/// O último comando de luz enviado pelo widget.
struct PedidoDeLuz: Equatable, Codable {
    let nome: String
    let acesa: Bool
    let enviado: Date

    func vale(em agora: Date) -> Bool {
        let idade = agora.timeIntervalSince(enviado)
        return idade >= 0 && idade < 5
    }
}
