/// Tipo de móvel de um cômodo.
enum TipoDeComodo: String, CaseIterable {
    case sala, cozinha, quarto, escritorio

    /// Escolhe pelo nome da luz; sem pista, vai alternando. Mesma regra do
    /// `_tipoDe` da tela Casa.
    static func de(nome: String, indice: Int) -> TipoDeComodo {
        let nome = nome.lowercased()
        let pistas: [(TipoDeComodo, [String])] = [
            (.cozinha, ["cozinha", "kitchen"]),
            (.quarto, ["quarto", "bed", "cama"]),
            (.escritorio, ["escrit", "office", "mesa"]),
            (.sala, ["sala", "living"]),
        ]
        return pistas.first { $0.1.contains(where: nome.contains) }?.0 ?? allCases[indice % allCases.count]
    }
}

/// Um pedaço da casa: uma luz, ou o aviso de que há mais luzes no app.
struct Comodo: Equatable {
    enum Conteudo: Equatable {
        case luz(Luz, TipoDeComodo)
        case mais(Int)
    }

    let conteudo: Conteudo
    /// Tamanho em células.
    let largura: Int
    let altura: Int

    var ocupaACasa: Bool { altura > Medidas.altura }

    enum Medidas {
        static let largura = 21
        static let altura = 15
        /// Dois cômodos e a parede entre eles.
        static let larguraInteira = 43
        static let alturaInteira = 31
    }
}

/// A casa em corte do widget pequeno.
enum CenaCasa {
    static let lado = 53
    /// Onde começa o primeiro cômodo, em células.
    static let origem = (x: 5, y: 16)

    /// Divide as luzes em andares. Até quatro cabem; com mais, o último cômodo
    /// diz quantas ficaram de fora.
    static func andares(_ luzes: [Luz], total: Int) -> [[Comodo]] {
        let sobram = max(total, luzes.count) > 4
        let mostradas = Array(luzes.prefix(sobram ? 3 : 4))
        var conteudos = mostradas.enumerated().map { i, luz in
            Comodo.Conteudo.luz(luz, .de(nome: luz.nome, indice: i))
        }
        if sobram { conteudos.append(.mais(max(total, luzes.count) - mostradas.count)) }

        let andares: [[Comodo.Conteudo]]
        switch conteudos.count {
        case 0: return []
        case 1, 2: andares = conteudos.map { [$0] }
        case 3: andares = [Array(conteudos.prefix(2)), [conteudos[2]]]
        default: andares = [Array(conteudos.prefix(2)), Array(conteudos.dropFirst(2))]
        }
        return andares.map { andar in
            andar.map { conteudo in
                Comodo(
                    conteudo: conteudo,
                    largura: andar.count == 1 ? Comodo.Medidas.larguraInteira : Comodo.Medidas.largura,
                    altura: andares.count == 1 ? Comodo.Medidas.alturaInteira : Comodo.Medidas.altura
                )
            }
        }
    }

    /// Céu, telhado, paredes e chão. Os cômodos entram por cima.
    static func fachada(_ ceu: Ceu) -> PixelGrade {
        var grade = PixelGrade(largura: lado, altura: lado)
        ceu.enfeitar(&grade, estrelas: [(3, 12), (9, 4), (47, 13), (44, 3), (50, 8), (14, 1)], nuvens: [])
        // O telhado tapa o meio do céu: o astro nasce à esquerda e se põe à direita.
        grade.carimbar(ceu.astro, x: ceu.caminho < 0.5 ? 4 : 41, y: 3)

        grade.bloco(x: 35, y: 2, largura: 5, altura: 9, "k") // chaminé
        for y in 3..<15 {
            let meia = 4 + (y - 3) * 2
            for x in (26 - meia)...(26 + meia) {
                grade.pintar(x, y, (x + y * 2) % 9 == 0 ? "O" : "o")
            }
        }
        grade.bloco(x: 4, y: 15, largura: 45, altura: 33, "k")
        grade.terreno { $0 < 3 || $0 > 49 ? 47 : 48 }
        grade.carimbar(Desenhos.florzinhas[0], x: 0, y: 43)
        grade.carimbar(Desenhos.florzinhas[3], x: 50, y: 44)
        return grade
    }

    /// O interior de um cômodo. `textoBranco`: o iPhone está pintando os
    /// textos de branco (ícones transparentes), então a parede acesa escurece.
    static func interior(_ comodo: Comodo, acesa: Bool, textoBranco: Bool = false) -> PixelGrade {
        var grade = PixelGrade(largura: comodo.largura, altura: comodo.altura)
        guard case .luz(_, let tipo) = comodo.conteudo else {
            grade.bloco(x: 0, y: 0, largura: grade.largura, altura: grade.altura, "Q")
            return grade
        }
        let piso = comodo.altura - 2
        grade.bloco(x: 0, y: 0, largura: grade.largura, altura: piso, acesa ? (textoBranco ? "E" : "y") : "q")
        grade.bloco(x: 0, y: piso, largura: grade.largura, altura: 2, acesa ? "t" : "Q")

        let grande = comodo.ocupaACasa
        let movel = grande ? Desenhos.moveisGrandes[tipo.rawValue] ?? [] : moveis[tipo] ?? []
        let larguraDoMovel = movel.map(\.count).max() ?? 0
        let folga = grande ? 3 : 1
        grade.carimbar(
            movel,
            x: comodo.largura - larguraDoMovel - folga,
            y: piso - movel.count,
            troca: acesa ? coresAcesas[tipo] ?? [:] : coresApagadas
        )
        if grande {
            grade.carimbar(luminaria, x: comodo.largura - 14, y: 0, troca: acesa
                ? ["f": "k", "u": "o", "z": "w"]
                : ["f": "m", "u": "m", "z": "Q"])
        }
        return grade
    }

    private static let coresAcesas: [TipoDeComodo: [Character: Character]] = [
        .sala: ["a": "o", "b": "1", "c": "d", "d": "k"],
        .cozinha: ["a": "d", "b": "w", "c": "b", "d": "m"],
        .quarto: ["a": "v", "b": "w", "c": "p", "d": "k"],
        .escritorio: ["a": "m", "b": "o", "c": "g", "d": "k"],
    ]
    private static let coresApagadas: [Character: Character] = ["a": "m", "b": "2", "c": "M", "d": "R"]

    private static let luminaria = [
        "....f....",
        "....f....",
        "....f....",
        "...uuu...",
        "..uuuuu..",
        ".uuuuuuu.",
        "...zzz...",
    ]

    /// Móveis pequenos: os do app não cabem num cômodo de 21 células.
    private static let moveis: [TipoDeComodo: [String]] = [
        .sala: [
            "..........c..",
            ".........ccc.",
            "aaaaaaaa..c..",
            "aaaaaaaa.cc..",
            "abbbbbba.ddd.",
            "abbbbbba.ddd.",
            "a......a.ddd.",
        ],
        .cozinha: [
            "bbbbb.......",
            "bbbdb.......",
            "ddddd..cc...",
            "bbbbb.ddddd.",
            "bbbdb.aaaaa.",
            "bbbbb.addda.",
            "bbbbb.aaaaa.",
        ],
        .quarto: [
            "d...........",
            "d...........",
            "dbbb........",
            "dbbbcccccccd",
            "daaaaaaaaaad",
            "daaaaaaaaaad",
            "d..........d",
        ],
        .escritorio: [
            "..aaaaaa....",
            "..acccca....",
            "..aaaaaa....",
            "....aa......",
            "dddddddddddd",
            ".d........d.",
            ".d........d.",
        ],
    ]
}
