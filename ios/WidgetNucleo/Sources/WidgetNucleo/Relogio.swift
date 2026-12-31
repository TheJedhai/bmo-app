import Foundation

/// Os instantes para os quais um widget se desenha com antecedência. É o que faz
/// o céu andar e os bichos trocarem de pose sem gastar rede.
enum Relogio {
    /// Quantas versões preparar por vez; cada uma ocupa memória da extensão.
    static let maximo = 20

    /// De `inicio` em diante, de 15 em 15 minutos, mais os instantes de
    /// `extras`. Para em `limite`, quando ele vier antes.
    static func instantes(de inicio: Date, extras: [Date] = [], limite: Date? = nil) -> [Date] {
        let quarto: TimeInterval = 15 * 60
        let proximo = (inicio.timeIntervalSince1970 / quarto).rounded(.down) * quarto + quarto
        let quartos = (0..<maximo).map { Date(timeIntervalSince1970: proximo + Double($0) * quarto) }
        let futuros = Set(quartos + extras).filter { data in
            data > inicio && limite.map { data < $0 } ?? true
        }
        return Array(([inicio] + futuros.sorted()).prefix(maximo))
    }

    static func meiaNoite(depoisDe data: Date, calendario: Calendar = .current) -> Date {
        let hoje = calendario.startOfDay(for: data)
        return calendario.date(byAdding: .day, value: 1, to: hoje) ?? data.addingTimeInterval(24 * 60 * 60)
    }
}
