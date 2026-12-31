import XCTest
@testable import WidgetNucleo

final class JardimTests: XCTestCase {
    func testAFlorAbreAosPoucos() {
        var agua = habito(1, vezesPorDia: 2)
        XCTAssertEqual(agua.flor, .broto)
        XCTAssertEqual(agua.situacao, "0 de 2")

        agua = agua.comMaisUma
        XCTAssertEqual(agua.flor, .meio)

        agua = agua.comMaisUma
        XCTAssertEqual(agua.flor, .aberta)
        XCTAssertEqual(agua.situacao, "2 de 2")
        XCTAssertEqual(agua.comMaisUma.vezes, 2, "não passa da meta")
    }

    func testMarcarTiraOPulado() {
        let pulado = habito(1, pulado: true)
        XCTAssertEqual(pulado.situacao, "pulado")
        XCTAssertEqual(pulado.comMaisUma.situacao, "feito")
    }

    func testSoQuatroDeHojeViramFlorMasTodosContam() {
        let jardim = Jardim([
            habito(1, vezes: 1),
            habito(2, valeHoje: false),
            habito(3),
            habito(4, pulado: true),
            habito(5),
            habito(6, vezes: 1),
        ])
        XCTAssertEqual(jardim.comFlor.map(\.id), [1, 3, 4, 5])
        XCTAssertEqual(jardim.progresso, 0.5, accuracy: 0.001)
        XCTAssertEqual(Jardim([]).progresso, 0)
    }

    func testTodoEstadoTemDesenhoEmTodoCanteiro() {
        for canteiro in 0..<CenaJardim.canteiros {
            for flor in [EstadoDaFlor.broto, .meio, .aberta] {
                let vazio = PixelGrade(largura: CenaJardim.larguraDoCanteiro, altura: CenaJardim.altura)
                XCTAssertNotEqual(CenaJardim.canteiro(canteiro, flor: flor, progresso: 0), vazio, "\(canteiro) \(flor)")
            }
        }
    }

    private func habito(
        _ id: Int, vezesPorDia: Int = 1, valeHoje: Bool = true, vezes: Int = 0, pulado: Bool = false
    ) -> Habito {
        Habito(id: id, titulo: "H\(id)", vezesPorDia: vezesPorDia, valeHoje: valeHoje, vezes: vezes, pulado: pulado)
    }
}
