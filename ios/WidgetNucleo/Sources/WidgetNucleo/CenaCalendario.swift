/// O lado esquerdo do calendário: céu, um bicho e o barranco que separa a lista.
enum CenaCalendario {
    static let largura = 113
    static let altura = 53

    static func montar(_ ceu: Ceu, bicho: BichoNaCena) -> PixelGrade {
        var grade = PixelGrade(largura: largura, altura: altura)
        ceu.enfeitar(
            &grade,
            estrelas: [(4, 30), (20, 27), (24, 19), (12, 27), (22, 15), (16, 2)],
            nuvens: [(13, 26)]
        )
        grade.carimbar(ceu.astro, x: 18, y: 3)
        grade.terreno(topo)
        // A linha clara para no alto do barranco; dali em diante é só terra.
        grade.bloco(x: 32, y: 0, largura: largura - 32, altura: altura, "n")
        grade.bloco(x: 30, y: 0, largura: 1, altura: 8, "L")

        grade.carimbar(Desenhos.florzinhas[1], x: 3, y: 41)
        let desenho = bicho.desenho
        grade.carimbar(desenho, x: bicho.bicho.ehGato ? 7 : 3, y: topo(0) - desenho.count + 1, troca: ceu.trocaDosBichos)
        return grade
    }

    /// A caixinha de concluir uma missão.
    static func caixinha(feita: Bool, atrasada: Bool) -> PixelGrade {
        var grade = PixelGrade(largura: 12, altura: 12)
        if feita {
            grade.carimbar(Desenhos.caixaFeita, x: 0, y: 0, troca: ["v": "g", "n": "x"])
        } else {
            grade.carimbar(Desenhos.caixaVazia, x: 0, y: 0, troca: ["r": atrasada ? "o" : "C", "q": "n"])
        }
        return grade
    }

    /// Altura do chão em cada coluna: plano até o pé do barranco e depois sobe.
    private static func topo(_ x: Int) -> Int {
        let barranco = [44, 43, 41, 37, 30, 18, 6]
        switch x {
        case ...22: return 45
        case 23..<(23 + barranco.count): return barranco[x - 23]
        default: return 0
        }
    }
}
