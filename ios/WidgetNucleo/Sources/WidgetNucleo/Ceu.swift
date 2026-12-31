import Foundation

/// Céu que muda com o horário: mesma tabela e mesmas regras do app
/// (`corDoCeu`, `momentoDoCeu` e `astroDoCeu`).
struct Ceu: Equatable {
    enum Momento { case noite, amanhecer, dia, entardecer }

    /// Hora com fração: 21h30 é 21,5.
    let hora: Double

    init(hora: Double) {
        self.hora = hora
    }

    init(em data: Date, calendario: Calendar = .current) {
        let partes = calendario.dateComponents([.hour, .minute], from: data)
        hora = Double(partes.hour ?? 0) + Double(partes.minute ?? 0) / 60
    }

    var momento: Momento {
        switch hora {
        case ..<5, 19.5...: return .noite
        case ..<7: return .amanhecer
        case ..<17: return .dia
        default: return .entardecer
        }
    }

    var cor: UInt32 {
        for (antes, depois) in zip(Self.marcas, Self.marcas.dropFirst()) where hora <= depois.hora {
            return Self.mistura(antes.cor, depois.cor, (hora - antes.hora) / (depois.hora - antes.hora))
        }
        return Self.noite
    }

    var temSol: Bool { hora >= 6 && hora < 18 }
    var astro: [String] { temSol ? Desenhos.sol : Desenhos.lua }

    /// De 0 (nascendo) a 1 (se pondo): onde o sol ou a lua está no arco.
    var caminho: Double {
        temSol ? (hora - 6) / 12 : (hora - 18 + 24).truncatingRemainder(dividingBy: 24) / 12
    }

    /// Letras que mudam à noite, para o gato preto não sumir.
    var trocaDosBichos: [Character: Character] { momento == .noite ? ["B": "N"] : [:] }

    /// Estrelas fora do dia (poucas ao amanhecer e ao entardecer) e nuvens de dia.
    func enfeitar(_ grade: inout PixelGrade, estrelas: [(x: Int, y: Int)], nuvens: [(x: Int, y: Int)]) {
        if momento == .dia {
            for nuvem in nuvens { grade.carimbar(Desenhos.nuvem, x: nuvem.x, y: nuvem.y) }
            return
        }
        for (k, estrela) in estrelas.enumerated() where momento == .noite || k % 3 == 0 {
            grade.pintar(estrela.x, estrela.y, k % 3 == 0 ? "y" : "m")
        }
    }

    private static let noite: UInt32 = 0x1B1745
    private static let azulDoDia: UInt32 = 0x3F86D9
    private static let marcas: [(hora: Double, cor: UInt32)] = [
        (0, noite), (4.5, noite), (6, 0x6B4FA0), (7.5, azulDoDia),
        (16.5, azulDoDia), (18, 0x9C4F8A), (19.5, noite), (24, noite),
    ]

    private static func mistura(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        [16, 8, 0].reduce(UInt32(0)) { cor, casa in
            let de = Double(a >> UInt32(casa) & 0xFF)
            let ate = Double(b >> UInt32(casa) & 0xFF)
            return cor | UInt32((de + (ate - de) * t).rounded()) << UInt32(casa)
        }
    }
}
