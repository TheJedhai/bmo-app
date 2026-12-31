import Foundation

/// O jardim dos hábitos. Cada um dos quatro primeiros hábitos do dia é uma
/// flor, na mesma ordem do app.
enum CenaJardim {
    static let largura = 113
    static let altura = 53
    static let canteiros = 4
    /// Largura de um canteiro, em células. A flor fica no meio.
    static let larguraDoCanteiro = 28

    /// Céu, chão-sorriso e bichos. O chão desce mais no meio conforme o dia
    /// avança, como no app; as flores entram por cima.
    static func fundo(_ ceu: Ceu, progresso: Double, bichos: [BichoNaCena]) -> PixelGrade {
        var grade = PixelGrade(largura: largura, altura: altura)
        ceu.enfeitar(
            &grade,
            estrelas: [(6, 5), (24, 3), (33, 11), (52, 4), (61, 12), (80, 3), (90, 9), (106, 6), (45, 9), (28, 18)],
            nuvens: [(20, 4), (78, 8)]
        )
        let alturaDoArco = 1 + 5 * (1 - sin(.pi * ceu.caminho))
        grade.carimbar(ceu.astro, x: Int((6 + 92 * ceu.caminho).rounded()), y: Int(alturaDoArco.rounded()))
        grade.terreno { chao($0, progresso: progresso) }

        for (vao, bicho) in bichos.prefix(canteiros - 1).enumerated() {
            let desenho = bicho.desenho
            let x = larguraDoCanteiro * (vao + 1) - (bicho.bicho.ehGato ? 7 : 11)
            let pe = max(chao(x + 4, progresso: progresso), chao(x + (desenho.first?.count ?? 0) - 5, progresso: progresso))
            grade.carimbar(desenho, x: x, y: pe - desenho.count + 1, troca: ceu.trocaDosBichos)
        }
        return grade
    }

    /// Um canteiro com a flor do hábito. `brilho`: a flor acabou de abrir.
    static func canteiro(_ indice: Int, flor: EstadoDaFlor, progresso: Double, brilho: Bool = false) -> PixelGrade {
        var grade = PixelGrade(largura: larguraDoCanteiro, altura: altura)
        let desenho = Desenhos.flores[especies[indice % especies.count] + flor.rawValue] ?? []
        let meio = larguraDoCanteiro / 2
        let base = chao(indice * larguraDoCanteiro + meio, progresso: progresso)
        let topo = base - desenho.count + 1
        grade.carimbar(desenho, x: meio - (desenho.first?.count ?? 0) / 2, y: topo)
        if brilho {
            let faiscas = [(-8, 3), (8, 3), (0, -4), (-6, -3), (6, -3), (-8, 9), (8, 9)]
            let cores: [Character] = ["w", "y", "p"]
            for (k, faisca) in faiscas.enumerated() {
                grade.bloco(x: meio + faisca.0, y: topo + 2 + faisca.1, largura: 1, altura: 2, cores[k % cores.count])
            }
        }
        return grade
    }

    static func chao(_ x: Int, progresso: Double) -> Int {
        let u = Double(x - 56) / 56
        return Int((27 + (2 + progresso * 4) * max(0, 1 - u * u)).rounded())
    }

    private static let especies = ["tulipa", "sol", "pom", "cacto"]
}
