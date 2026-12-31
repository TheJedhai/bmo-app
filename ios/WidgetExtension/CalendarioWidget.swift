import AppIntents
import SwiftUI
import WidgetKit

/// Hoje e amanhã, uma linha por item. A caixinha conclui a missão.
struct CalendarioWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: NomeDoWidget.calendario, provider: CalendarioProvider()) { CalendarioView(versao: $0) }
            .configurationDisplayName("Calendário")
            .description("Eventos e missões de hoje e amanhã.")
            .supportedFamilies([.systemMedium])
            .contentMarginsDisabled()
    }
}

struct CalendarioVersao: TimelineEntry {
    let date: Date
    let agenda: Agenda?
    var aviso: String?

    static var exemplo: CalendarioVersao {
        let agora = Date()
        let amanha = Relogio.meiaNoite(depoisDe: agora)
        let dias = [
            RespostaCalendario.Dia(
                data: Agenda.chave(agora),
                eventos: [.init(titulo: "Mercado", diaTodo: true, inicio: nil, fim: nil, cor: "#7CCBFF")],
                eventosDeFora: 0,
                missoes: [
                    .init(id: 1, titulo: "Pagar a conta de luz", hora: nil, atrasada: true),
                    .init(id: 2, titulo: "Regar as plantas", hora: "16:00", atrasada: false),
                ],
                missoesDeFora: 0
            ),
            RespostaCalendario.Dia(
                data: Agenda.chave(amanha),
                eventos: [.init(titulo: "Almoço em família", diaTodo: false, inicio: "12:30", fim: nil, cor: "#FF8FB1")],
                eventosDeFora: 0,
                missoes: [],
                missoesDeFora: 0
            ),
        ]
        return CalendarioVersao(date: agora, agenda: Agenda(RespostaCalendario(dias: dias), em: agora))
    }
}

struct CalendarioProvider: TimelineProvider {
    func placeholder(in context: Context) -> CalendarioVersao { .exemplo }

    func getSnapshot(in context: Context, completion: @escaping (CalendarioVersao) -> Void) {
        completion(.exemplo)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CalendarioVersao>) -> Void) {
        Task {
            let leitura: Leitura<RespostaCalendario> = await Memoria.ler("/api/v1/widget/calendar")
            let agora = Date()
            let meiaNoite = Relogio.meiaNoite(depoisDe: agora)
            let fins = leitura.resposta.map { Agenda.fins($0, de: agora) } ?? []
            completion(LinhaDoTempo.montar(
                de: agora,
                recado: Memoria.tirarRecado(de: NomeDoWidget.calendario),
                aviso: leitura.aviso,
                extras: fins + [meiaNoite],
                atualizarEm: min(agora.addingTimeInterval(30 * 60), meiaNoite)
            ) { data, aviso in
                CalendarioVersao(date: data, agenda: leitura.resposta.flatMap { Agenda($0, em: data) }, aviso: aviso)
            })
        }
    }
}

/// Conclui uma missão sem abrir o app. Sobre `SetValueIntent` e os valores já
/// prontos na criação, ver `AlternarLuz`.
struct ConcluirMissao: SetValueIntent {
    static let title: LocalizedStringResource = "Concluir missão"

    @Parameter(title: "Missão") var missao: Int
    @Parameter(title: "Concluída") var value: Bool

    init() {}

    init(missao: Int) {
        self.missao = missao
        value = true
    }

    func perform() async throws -> some IntentResult {
        defer { WidgetCenter.shared.reloadTimelines(ofKind: NomeDoWidget.calendario) }
        do {
            try await Servidor.enviar("/api/v1/tasks/\(missao)/complete")
        } catch {
            Memoria.deixarRecado(Self.recado(para: error), para: NomeDoWidget.calendario)
            throw error
        }
        // Dá tempo de ver a caixinha marcada antes de a linha sair da lista.
        try? await Task.sleep(for: .milliseconds(600))
        return .result()
    }

    private static func recado(para erro: Error) -> String {
        if case Servidor.Falha.recusou(_, "parent_blocked_by_pending_subtasks") = erro {
            return "Conclua as etapas primeiro"
        }
        return "Não consegui concluir"
    }
}

// MARK: - Desenho

struct CalendarioView: View {
    let versao: CalendarioVersao

    var body: some View {
        let ceu = Ceu(em: versao.date)
        Palco(largura: 338, altura: 158) { escala in
            PixelImagem(grade: CenaCalendario.montar(ceu, bicho: .escolher(em: versao.date)), escala: escala)
            if let agenda = versao.agenda {
                DiaView(agenda: agenda, escala: escala)
                ListaView(agenda: agenda, escala: escala)
                    .padding(.leading, 106 * escala)
                    .padding(.trailing, 14 * escala)
                    .padding(.top, 12 * escala)
            }
            if let aviso = versao.aviso {
                Placa(texto: aviso, escala: escala)
                    .padding(.trailing, 14 * escala)
                    .padding(.bottom, 7 * escala)
                    .frame(width: 338 * escala, height: 158 * escala, alignment: .bottomTrailing)
            }
        }
        .widgetURL(URL(string: "bmo://go/calendario"))
        .containerBackground(for: .widget) { Color(rgb: ceu.cor) }
    }
}

private struct DiaView: View {
    let agenda: Agenda
    let escala: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(agenda.semana)
                .font(.pixel(21 * escala))
                .fixedSize()
                .frame(height: 20 * escala)
            Text(String(agenda.dia))
                .font(.pixel(54 * escala))
                .fixedSize()
                .frame(height: 44 * escala)
        }
        .foregroundStyle(Color(rgb: Paleta.creme))
        .padding(.leading, 14 * escala)
        .padding(.top, 11 * escala)
    }
}

private struct ListaView: View {
    let agenda: Agenda
    let escala: CGFloat

    private var tudoLivre: Bool { agenda.fraseDeHoje != nil && agenda.resumoDeAmanha == "livre" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let frase = agenda.fraseDeHoje {
                Text(frase)
                    .font(.pixel(23 * escala))
                    .foregroundStyle(Color(rgb: Paleta.creme))
                    .frame(height: 34 * escala)
            }
            linhas(agenda.hoje, cor: Paleta.creme)
            if agenda.maisHoje > 0 {
                Text("mais \(agenda.maisHoje) hoje")
                    .font(.corpo(13 * escala))
                    .foregroundStyle(Color(rgb: Paleta.apagado))
                    .frame(height: 24 * escala)
                    .padding(.leading, LinhaView.recuo * escala)
            }
            if let resumo = agenda.resumoDeAmanha {
                HStack(alignment: .firstTextBaseline) {
                    Text("amanhã").font(.pixel(18 * escala))
                    Spacer(minLength: 0)
                    if !tudoLivre { Text(resumo).font(.corpo(13 * escala)) }
                }
                .foregroundStyle(Color(rgb: Paleta.apagado))
                .frame(height: 23 * escala)
            }
            if tudoLivre {
                Text("Livre também")
                    .font(.corpo(14.5 * escala))
                    .foregroundStyle(Color(rgb: Paleta.cremeSuave))
                    .frame(height: 26 * escala)
            }
            linhas(agenda.amanha, cor: Paleta.cremeSuave)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func linhas(_ linhas: [LinhaDaAgenda], cor: UInt32) -> some View {
        ForEach(Array(linhas.enumerated()), id: \.offset) { _, linha in
            LinhaView(linha: linha, cor: cor, escala: escala)
        }
    }
}

private struct LinhaView: View {
    /// Onde o título começa, depois da caixinha ou do pontinho.
    static let recuo: CGFloat = 24

    let linha: LinhaDaAgenda
    let cor: UInt32
    let escala: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            marcador
            Text(linha.titulo)
                .font(.corpo(14.5 * escala))
                .foregroundStyle(Color(rgb: cor))
                .lineLimit(1)
            Spacer(minLength: 8 * escala)
            Text(linha.quando)
                .font(.corpo(13 * escala))
                .foregroundStyle(Color(rgb: atrasada ? Paleta.perigo : Paleta.apagado))
                .fixedSize()
        }
        .frame(height: 26 * escala)
    }

    private var atrasada: Bool {
        if case .missao(_, true) = linha.tipo { return true }
        return false
    }

    @ViewBuilder
    private var marcador: some View {
        switch linha.tipo {
        case .missao(let id, let atrasada):
            Toggle(isOn: false, intent: ConcluirMissao(missao: id)) { EmptyView() }
                .toggleStyle(EstiloDeCaixinha(atrasada: atrasada, escala: escala))
                .accessibilityLabel(Text("Concluir \(linha.titulo)"))
        case .evento(let cor):
            PontoDeCor()
                .fill(Color(rgb: cor))
                .frame(width: 11 * escala, height: 11 * escala)
                .padding(.leading, 4 * escala)
                .padding(.trailing, 9 * escala)
        }
    }
}

/// A área de toque passa da caixinha para os lados, para ser fácil de acertar.
private struct EstiloDeCaixinha: ToggleStyle {
    private static let lado: CGFloat = 19
    private static let alvo = CGSize(width: 36, height: 26)

    let atrasada: Bool
    let escala: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        PixelImagem(
            grade: CenaCalendario.caixinha(feita: configuration.isOn, atrasada: atrasada),
            celula: Self.lado / 12,
            escala: escala
        )
        .frame(width: Self.alvo.width * escala, height: Self.alvo.height * escala)
        .contentShape(Rectangle())
        .padding(.leading, -8 * escala)
        .padding(.trailing, (LinhaView.recuo + 8 - Self.alvo.width) * escala)
    }
}

/// Quadradinho de cantos cortados, com a cor do calendário do evento.
private struct PontoDeCor: Shape {
    func path(in area: CGRect) -> Path {
        let quarto = area.width / 4
        var desenho = Path()
        desenho.addRect(CGRect(x: area.minX + quarto, y: area.minY, width: quarto * 2, height: area.height))
        desenho.addRect(CGRect(x: area.minX, y: area.minY + quarto, width: area.width, height: quarto * 2))
        return desenho
    }
}
