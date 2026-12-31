import XCTest
@testable import WidgetNucleo

final class AgendaTests: XCTestCase {
    private let calendario = Calendar.deBrasilia

    func testOrdenaAtrasadaDepoisSemHoraDepoisPelaHora() throws {
        let hoje = dia(
            "2026-12-30",
            eventos: [evento("Mercado", "18:30", "19:30"), evento("Feriado", nil, nil, diaTodo: true)],
            missoes: [missao(2, "Banho", hora: "16:00"), missao(1, "Conta de luz", atrasada: true)]
        )
        let agenda = try XCTUnwrap(montar([hoje], "2026-12-30 09:00"))

        XCTAssertEqual(agenda.hoje.map(\.titulo), ["Conta de luz", "Feriado", "Banho", "Mercado"])
        XCTAssertEqual(agenda.hoje.map(\.quando), ["atraso", "dia todo", "16:00", "18:30"])
        XCTAssertEqual(agenda.semana, "qua")
        XCTAssertEqual(agenda.dia, 30)
    }

    func testTiraOEventoQueAcabou() throws {
        let hoje = dia("2026-12-30", eventos: [
            evento("Acabou", "08:00", "09:00"),
            evento("Em andamento", "08:30", "10:00"),
            evento("Só começo, já foi", "08:45", nil),
            evento("Vira a noite", "22:00", "02:00"),
        ])
        let agenda = try XCTUnwrap(montar([hoje], "2026-12-30 09:00"))
        XCTAssertEqual(agenda.hoje.map(\.titulo), ["Em andamento", "Vira a noite"])
    }

    func testHojeVazioMostraAteTresDeAmanha() throws {
        let amanha = dia("2026-12-31", eventos: (1...5).map { evento("E\($0)", "1\($0):00", nil) }, eventosDeFora: 2)
        let dias = [dia("2026-12-30"), amanha]

        let manha = try XCTUnwrap(montar(dias, "2026-12-30 09:00"))
        XCTAssertEqual(manha.fraseDeHoje, "Dia livre")
        XCTAssertEqual(manha.amanha.count, 3)
        XCTAssertEqual(manha.resumoDeAmanha, "mais 4")

        let noite = try XCTUnwrap(montar(dias, "2026-12-30 21:00"))
        XCTAssertEqual(noite.fraseDeHoje, "Nada mais hoje")
    }

    func testDivideAsCincoLinhas() throws {
        // hoje, amanhã -> linhas de hoje, mais de hoje, linhas de amanhã, resumo
        let casos: [(Int, Int, Int, Int, Int, String?)] = [
            (1, 1, 1, 0, 1, ""),
            (1, 0, 1, 0, 0, "livre"),
            (3, 3, 3, 0, 1, "mais 2"),
            (4, 3, 4, 0, 0, "3 itens"),
            (4, 1, 4, 0, 0, "1 item"),
            (5, 0, 5, 0, 0, nil),
            (5, 2, 4, 1, 0, nil),
        ]
        for (hoje, amanha, linhasHoje, maisHoje, linhasAmanha, resumo) in casos {
            let agenda = try XCTUnwrap(montar(
                [dia("2026-12-30", missoes: missoes(hoje)), dia("2026-12-31", missoes: missoes(amanha))],
                "2026-12-30 09:00"
            ))
            XCTAssertEqual(agenda.hoje.count, linhasHoje, "hoje \(hoje), amanhã \(amanha)")
            XCTAssertEqual(agenda.maisHoje, maisHoje, "hoje \(hoje), amanhã \(amanha)")
            XCTAssertEqual(agenda.amanha.count, linhasAmanha, "hoje \(hoje), amanhã \(amanha)")
            XCTAssertEqual(agenda.resumoDeAmanha, resumo, "hoje \(hoje), amanhã \(amanha)")
        }
    }

    func testContaOQueOServidorDeixouDeFora() throws {
        let hoje = dia("2026-12-30", missoes: missoes(5), missoesDeFora: 3)
        let agenda = try XCTUnwrap(montar([hoje], "2026-12-30 09:00"))
        XCTAssertEqual(agenda.hoje.count, 4)
        XCTAssertEqual(agenda.maisHoje, 4)
    }

    func testDepoisDaMeiaNoiteAmanhaViraHoje() throws {
        let dias = [dia("2026-12-30", missoes: missoes(1)), dia("2026-12-31", eventos: [evento("Virada", "22:00", nil)])]
        let agenda = try XCTUnwrap(montar(dias, "2026-12-31 00:05"))
        XCTAssertEqual(agenda.hoje.map(\.titulo), ["Virada"])
        XCTAssertNil(agenda.resumoDeAmanha, "nada se sabe do dia 1º")
    }

    func testRespostaVelhaNaoViraAgenda() {
        XCTAssertNil(montar([dia("2026-12-28")], "2026-12-30 09:00"))
    }

    func testFinsSaoSoOsQueAindaVem() {
        let resposta = RespostaCalendario(dias: [dia("2026-12-30", eventos: [
            evento("Passou", "08:00", "09:00"),
            evento("Vem", "10:00", "11:30"),
            evento("Dia todo", nil, nil, diaTodo: true),
        ])])
        let fins = Agenda.fins(resposta, de: .em("2026-12-30 09:30"), calendario: calendario)
        XCTAssertEqual(fins, [.em("2026-12-30 11:30")])
    }

    func testLeORespostaDoServidor() throws {
        let json = """
        {"kind": "calendar", "generated_at": "2026-12-30T12:00:00Z", "days": [{
          "date": "2026-12-30", "is_today": true,
          "events": [{"title": null, "all_day": false, "start_time": "09:05", "end_time": null, "kind": "meeting", "color": "#FF8FB1"}],
          "events_omitted": 0,
          "tasks": [{"task_id": 7, "title": "Regar", "due_time": null, "priority": 1, "is_overdue": false}],
          "tasks_omitted": 0}]}
        """
        let resposta = try JSONDecoder().decode(RespostaCalendario.self, from: Data(json.utf8))
        let agenda = try XCTUnwrap(Agenda(resposta, em: .em("2026-12-30 08:00"), calendario: calendario))
        XCTAssertEqual(agenda.hoje, [
            LinhaDaAgenda(tipo: .missao(id: 7, atrasada: false), titulo: "Regar", quando: ""),
            LinhaDaAgenda(tipo: .evento(cor: 0xFF8FB1), titulo: "Sem título", quando: "9:05"),
        ])
    }

    // MARK: - Ajudas

    private func montar(_ dias: [RespostaCalendario.Dia], _ quando: String) -> Agenda? {
        Agenda(RespostaCalendario(dias: dias), em: .em(quando), calendario: calendario)
    }

    private func dia(
        _ data: String,
        eventos: [RespostaCalendario.Evento] = [],
        eventosDeFora: Int = 0,
        missoes: [RespostaCalendario.Missao] = [],
        missoesDeFora: Int = 0
    ) -> RespostaCalendario.Dia {
        .init(data: data, eventos: eventos, eventosDeFora: eventosDeFora, missoes: missoes, missoesDeFora: missoesDeFora)
    }

    private func evento(_ titulo: String, _ inicio: String?, _ fim: String?, diaTodo: Bool = false) -> RespostaCalendario.Evento {
        .init(titulo: titulo, diaTodo: diaTodo, inicio: inicio, fim: fim, cor: "#7CCBFF")
    }

    private func missao(_ id: Int, _ titulo: String, hora: String? = nil, atrasada: Bool = false) -> RespostaCalendario.Missao {
        .init(id: id, titulo: titulo, hora: hora, atrasada: atrasada)
    }

    private func missoes(_ quantas: Int) -> [RespostaCalendario.Missao] {
        (0..<quantas).map { missao($0, "M\($0)") }
    }
}
