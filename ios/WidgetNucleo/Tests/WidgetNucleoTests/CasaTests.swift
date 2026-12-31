import XCTest
@testable import WidgetNucleo

final class CasaTests: XCTestCase {
    func testCadaQuantidadeDeLuzesOcupaACasaInteira() {
        let esperado: [Int: [Int]] = [0: [], 1: [1], 2: [1, 1], 3: [2, 1], 4: [2, 2], 6: [2, 2]]
        for (quantas, porAndar) in esperado {
            let andares = CenaCasa.andares(luzes(quantas), total: quantas)
            XCTAssertEqual(andares.map(\.count), porAndar, "\(quantas) luzes")
            for andar in andares {
                let paredes = andar.count - 1
                XCTAssertEqual(andar.map(\.largura).reduce(0, +) + paredes, Comodo.Medidas.larguraInteira)
            }
        }
    }

    func testComMaisDeQuatroOUltimoComodoContaAsQueFaltam() {
        let ultimo = CenaCasa.andares(luzes(6), total: 9).last?.last
        XCTAssertEqual(ultimo?.conteudo, .mais(6))
    }

    func testMovelPeloNomeDaLuz() {
        XCTAssertEqual(TipoDeComodo.de(nome: "Luz do Quarto", indice: 0), .quarto)
        XCTAssertEqual(TipoDeComodo.de(nome: "Escritório", indice: 0), .escritorio)
        XCTAssertEqual(TipoDeComodo.de(nome: "Varanda", indice: 1), .cozinha)
    }

    func testOToqueValeAteALampadaConfirmar() {
        let resposta = RespostaLuzes(total: 1, luzes: [Luz(nome: "Sala", acesa: false)])
        let pedido = PedidoDeLuz(nome: "Sala", acesa: true, enviado: .em("2026-12-30 09:00"))

        XCTAssertEqual(resposta.aplicando(pedido, em: pedido.enviado + 1).luzes, [Luz(nome: "Sala", acesa: true)])
        XCTAssertEqual(resposta.aplicando(pedido, em: pedido.enviado + 6), resposta)
        XCTAssertEqual(resposta.aplicando(nil, em: pedido.enviado), resposta)
    }

    func testLeARespostaDoServidor() throws {
        let json = """
        {"kind": "lights", "generated_at": "2026-12-30T12:00:00Z", "total_count": 2, "summary": {"on_count": 1, "total": 2},
         "items": [{"light": "Sala", "state": "ON", "deep_link": ""}, {"light": "Quarto", "state": "OFF", "deep_link": ""}]}
        """
        XCTAssertEqual(
            try JSONDecoder().decode(RespostaLuzes.self, from: Data(json.utf8)),
            RespostaLuzes(total: 2, luzes: [Luz(nome: "Sala", acesa: true), Luz(nome: "Quarto", acesa: false)])
        )
    }

    private func luzes(_ quantas: Int) -> [Luz] {
        (0..<quantas).map { Luz(nome: "Luz \($0)", acesa: false) }
    }
}
