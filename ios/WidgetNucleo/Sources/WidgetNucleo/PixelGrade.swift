/// Grade de pixels. Cada célula guarda a letra da cor em `Paleta`, ou `nil`
/// quando está vazia. É a versão em Swift do `PixelGrid` do app.
struct PixelGrade: Equatable {
    let largura: Int
    let altura: Int
    private(set) var celulas: [Character?]

    init(largura: Int, altura: Int) {
        self.largura = largura
        self.altura = altura
        celulas = Array(repeating: nil, count: largura * altura)
    }

    subscript(x: Int, y: Int) -> Character? {
        contem(x, y) ? celulas[y * largura + x] : nil
    }

    /// Pinta uma célula; fora da grade não faz nada.
    mutating func pintar(_ x: Int, _ y: Int, _ letra: Character) {
        guard contem(x, y) else { return }
        celulas[y * largura + x] = letra
    }

    mutating func bloco(x: Int, y: Int, largura: Int, altura: Int, _ letra: Character) {
        for linha in y..<(y + altura) {
            for coluna in x..<(x + largura) {
                pintar(coluna, linha, letra)
            }
        }
    }

    /// Carimba um desenho com o canto de cima à esquerda em (x, y). `troca`
    /// muda letras na hora, para o mesmo desenho servir aceso e apagado.
    mutating func carimbar(_ desenho: [String], x: Int, y: Int, troca: [Character: Character] = [:]) {
        for (j, linha) in desenho.enumerated() {
            for (i, letra) in linha.enumerated() where letra != "." {
                pintar(x + i, y + j, troca[letra] ?? letra)
            }
        }
    }

    /// Pinta o chão: a linha clara em `topo(x)` e a terra dali para baixo.
    mutating func terreno(_ topo: (Int) -> Int) {
        for x in 0..<largura {
            let inicio = topo(x)
            let vizinhos = max(topo(max(0, x - 1)), topo(min(largura - 1, x + 1)))
            let fimDaLinha = max(inicio + 2, vizinhos)
            for y in inicio..<max(inicio, altura) {
                pintar(x, y, y < fimDaLinha ? "L" : "n")
            }
        }
    }

    /// Bytes RGBA, com cada célula virando um quadrado de `lado` pixels.
    func rgba(lado: Int) -> [UInt8] {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(celulas.count * lado * lado * 4)
        for y in 0..<altura {
            var linha: [UInt8] = []
            linha.reserveCapacity(largura * lado * 4)
            for x in 0..<largura {
                let pixel = Self.bytes(celulas[y * largura + x])
                for _ in 0..<lado { linha.append(contentsOf: pixel) }
            }
            for _ in 0..<lado { bytes.append(contentsOf: linha) }
        }
        return bytes
    }

    private func contem(_ x: Int, _ y: Int) -> Bool {
        x >= 0 && y >= 0 && x < largura && y < altura
    }

    private static func bytes(_ letra: Character?) -> [UInt8] {
        guard let letra, let rgb = Paleta.cores[letra] else { return [0, 0, 0, 0] }
        return [UInt8(rgb >> 16 & 0xFF), UInt8(rgb >> 8 & 0xFF), UInt8(rgb & 0xFF), 255]
    }
}
