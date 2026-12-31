import XCTest
@testable import WidgetNucleo

final class CeuTests: XCTestCase {
    /// Valores de `corDoCeu`, no app.
    func testCorDoCeuIgualADoApp() {
        let esperado: [(Double, UInt32)] = [(0, 0x1B1745), (6, 0x6B4FA0), (12, 0x3F86D9), (18, 0x9C4F8A), (21.5, 0x1B1745), (24, 0x1B1745)]
        for (hora, cor) in esperado {
            XCTAssertEqual(Ceu(hora: hora).cor, cor, "\(hora)h")
        }
    }

    func testSolDeDiaELuaDeNoite() {
        XCTAssertTrue(Ceu(hora: 6).temSol)
        XCTAssertFalse(Ceu(hora: 18).temSol)
        XCTAssertEqual(Ceu(hora: 12).caminho, 0.5, accuracy: 0.001)
        XCTAssertEqual(Ceu(hora: 0).caminho, 0.5, accuracy: 0.001)
    }

    func testTodaLetraDosDesenhosTemCor() {
        let deFora: Set<Character> = ["."]
        let desenhos = Array(Desenhos.flores.values) + Array(Desenhos.bichos.values) + Desenhos.florzinhas
            + [Desenhos.sol, Desenhos.lua, Desenhos.nuvem]
        let letras = Set(desenhos.flatMap { $0.joined() }).subtracting(deFora)
        XCTAssertEqual(letras.filter { Paleta.cores[$0] == nil }, [])
    }

    func testTodoBichoTemDesenhoEmTodaPose() {
        for bicho in Bicho.allCases {
            for pose in bicho.poses {
                XCTAssertFalse(bicho.desenho(pose).isEmpty, "\(bicho) \(pose)")
            }
        }
    }

    func testBichosNaoSeRepetemNaMesmaCena() {
        for quarto in 0..<96 {
            let cena = BichoNaCena.escolher(3, em: Date(timeIntervalSince1970: Double(quarto) * 900))
            XCTAssertEqual(Set(cena.map(\.bicho)).count, 3)
        }
    }

    func testInstantesParamNoLimite() {
        let instantes = Relogio.instantes(
            de: .em("2026-12-30 23:20"), extras: [.em("2026-12-30 23:40")], limite: .em("2026-12-31 00:00")
        )
        XCTAssertEqual(instantes, [
            .em("2026-12-30 23:20"), .em("2026-12-30 23:30"), .em("2026-12-30 23:40"), .em("2026-12-30 23:45"),
        ])
        XCTAssertEqual(Relogio.instantes(de: .em("2026-12-30 10:00")).count, Relogio.maximo)
    }
}
