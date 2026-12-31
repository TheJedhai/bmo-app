import Foundation

/// Os bichos do Jedhai. No app eles andam; num widget nada se mexe sozinho,
/// então cada atualização mostra outros bichos, em outras poses.
enum Bicho: String, CaseIterable {
    case balder = "Balder"
    case zuko = "Zuko"
    case bartolomeu = "Bartolomeu"
    case nyako = "Nyako"

    enum Pose: String {
        case frente
        case abanando = "frente_rabo"
        case dePe = "pe"
        case sentado = "senta"
        case lambendo = "lambe1"
    }

    var ehGato: Bool { self == .bartolomeu || self == .nyako }

    var poses: [Pose] {
        ehGato ? [.frente, .sentado, .lambendo] : [.frente, .abanando, .dePe]
    }

    func desenho(_ pose: Pose) -> [String] {
        Desenhos.bichos["\(rawValue).\(pose.rawValue)"] ?? []
    }
}

/// Um bicho numa pose.
struct BichoNaCena: Equatable {
    let bicho: Bicho
    let pose: Bicho.Pose

    var desenho: [String] { bicho.desenho(pose) }

    /// Quem aparece sozinho no calendário em `data`.
    static func escolher(em data: Date) -> BichoNaCena {
        let quarto = Int(data.timeIntervalSince1970 / (15 * 60))
        return naVez(quarto, 0)
    }

    /// Quem aparece em `data`. A escolha sai do relógio (muda a cada 15
    /// minutos), então a mesma hora desenha sempre a mesma cena.
    static func escolher(_ quantos: Int, em data: Date) -> [BichoNaCena] {
        let quarto = Int(data.timeIntervalSince1970 / (15 * 60))
        return (0..<min(quantos, Bicho.allCases.count)).map { naVez(quarto, $0) }
    }

    private static func naVez(_ quarto: Int, _ i: Int) -> BichoNaCena {
        let bicho = Bicho.allCases[(quarto + i) % Bicho.allCases.count]
        return BichoNaCena(bicho: bicho, pose: bicho.poses[(quarto / 4 + i) % bicho.poses.count])
    }
}
