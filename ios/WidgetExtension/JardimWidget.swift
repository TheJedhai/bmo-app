import AppIntents
import SwiftUI
import WidgetKit

/// Os quatro primeiros hábitos do dia, cada um na sua flor. Tocar na flor
/// marca o hábito uma vez.
struct JardimWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: NomeDoWidget.jardim, provider: JardimProvider()) { JardimView(versao: $0) }
            .configurationDisplayName("Jardim")
            .description("Toque na flor para marcar o hábito.")
            .supportedFamilies([.systemMedium])
            .contentMarginsDisabled()
    }
}

struct JardimVersao: TimelineEntry {
    let date: Date
    let jardim: Jardim?
    var aviso: String?

    static var exemplo: JardimVersao {
        let habitos = [("Beber água", 3, 8), ("Passear os cachorros", 1, 2), ("Ler um pouco", 1, 1), ("Alongar", 0, 1)]
        return JardimVersao(date: .now, jardim: Jardim(habitos.enumerated().map { i, habito in
            Habito(id: i, titulo: habito.0, vezesPorDia: habito.2, valeHoje: true, vezes: habito.1, pulado: false)
        }))
    }
}

struct JardimProvider: TimelineProvider {
    func placeholder(in context: Context) -> JardimVersao { .exemplo }

    func getSnapshot(in context: Context, completion: @escaping (JardimVersao) -> Void) {
        completion(.exemplo)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<JardimVersao>) -> Void) {
        Task {
            let leitura: Leitura<[Habito]> = await Memoria.ler("/api/v1/habits/today")
            let agora = Date()
            let jardim = leitura.resposta.map(Jardim.init)
            // À meia-noite as contagens zeram, e só o servidor sabe quais
            // hábitos valem no dia novo: nenhuma versão passa dela.
            let meiaNoite = Relogio.meiaNoite(depoisDe: agora)
            completion(LinhaDoTempo.montar(
                de: agora,
                recado: Memoria.tirarRecado(de: NomeDoWidget.jardim),
                aviso: leitura.aviso,
                limite: meiaNoite,
                atualizarEm: min(agora.addingTimeInterval(30 * 60), meiaNoite)
            ) { data, aviso in
                JardimVersao(date: data, jardim: jardim, aviso: aviso)
            })
        }
    }
}

/// Marca um hábito mais uma vez, sem abrir o app. Sobre `SetValueIntent` e os
/// valores já prontos na criação, ver `AlternarLuz`.
struct MarcarHabito: SetValueIntent {
    static let title: LocalizedStringResource = "Marcar hábito"

    @Parameter(title: "Hábito") var habito: Int
    @Parameter(title: "Marcado") var value: Bool

    init() {}

    init(habito: Int) {
        self.habito = habito
        value = true
    }

    func perform() async throws -> some IntentResult {
        defer { WidgetCenter.shared.reloadTimelines(ofKind: NomeDoWidget.jardim) }
        do {
            try await Servidor.enviar("/api/v1/habits/\(habito)/check")
        } catch {
            Memoria.deixarRecado("Não consegui marcar", para: NomeDoWidget.jardim)
            throw error
        }
        // Dá tempo de ver a flor abrir antes de o jardim se redesenhar.
        try? await Task.sleep(for: .milliseconds(600))
        return .result()
    }
}

// MARK: - Desenho

struct JardimView: View {
    let versao: JardimVersao

    var body: some View {
        let ceu = Ceu(em: versao.date)
        let jardim = versao.jardim ?? Jardim([])
        Palco(largura: 338, altura: 158) { escala in
            PixelImagem(
                grade: CenaJardim.fundo(ceu, progresso: jardim.progresso, bichos: BichoNaCena.escolher(3, em: versao.date)),
                escala: escala
            )
            HStack(spacing: 0) {
                ForEach(Array(jardim.comFlor.enumerated()), id: \.element.id) { indice, habito in
                    CanteiroView(indice: indice, habito: habito, progresso: jardim.progresso, escala: escala)
                }
            }
            if jardim.comFlor.isEmpty, versao.jardim != nil {
                Text("Nenhum hábito para hoje")
                    .font(.pixel(23 * escala))
                    .foregroundStyle(Color(rgb: Paleta.creme))
                    .padding(.bottom, 12 * escala)
                    .frame(width: 338 * escala, height: 158 * escala, alignment: .bottom)
            }
            if let aviso = versao.aviso {
                Placa(texto: aviso, escala: escala)
                    .padding(.trailing, 14 * escala)
                    .padding(.top, 10 * escala)
                    .frame(width: 338 * escala, height: 158 * escala, alignment: .topTrailing)
            }
        }
        .widgetURL(URL(string: "bmo://go/habitos"))
        .containerBackground(for: .widget) { Color(rgb: ceu.cor) }
    }
}

private struct CanteiroView: View {
    let indice: Int
    let habito: Habito
    let progresso: Double
    let escala: CGFloat

    var body: some View {
        if habito.feito {
            FlorView(indice: indice, habito: habito, progresso: progresso, escala: escala)
        } else {
            Toggle(isOn: false, intent: MarcarHabito(habito: habito.id)) { EmptyView() }
                .toggleStyle(EstiloDeCanteiro(indice: indice, habito: habito, progresso: progresso, escala: escala))
                .accessibilityLabel(Text("Marcar \(habito.titulo) \(habito.situacao)"))
        }
    }
}

/// O canteiro inteiro é o botão. Ligado quer dizer "acabou de ser tocado": a
/// flor já aparece com mais uma vez, antes de o servidor responder.
private struct EstiloDeCanteiro: ToggleStyle {
    let indice: Int
    let habito: Habito
    let progresso: Double
    let escala: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let mostrado = configuration.isOn ? habito.comMaisUma : habito
        FlorView(
            indice: indice,
            habito: mostrado,
            progresso: progresso,
            escala: escala,
            brilho: configuration.isOn && mostrado.feito
        )
        .contentShape(Rectangle())
    }
}

private struct FlorView: View {
    let indice: Int
    let habito: Habito
    let progresso: Double
    let escala: CGFloat
    var brilho = false

    var body: some View {
        ZStack(alignment: .top) {
            PixelImagem(
                grade: CenaJardim.canteiro(indice, flor: habito.flor, progresso: progresso, brilho: brilho),
                escala: escala
            )
            VStack(spacing: 0) {
                Text(habito.titulo)
                    .font(.corpo(12.5 * escala))
                    .foregroundStyle(Color(rgb: Paleta.creme))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.center)
                Text(habito.situacao)
                    .font(.corpo(11.5 * escala))
                    .foregroundStyle(Color(rgb: habito.feito ? Paleta.verde : Paleta.apagado))
            }
            .padding(.horizontal, 4 * escala)
            .padding(.top, 107 * escala)
        }
        .frame(
            width: CGFloat(CenaJardim.larguraDoCanteiro) * PixelImagem.celula * escala,
            height: 158 * escala,
            alignment: .top
        )
        .accessibilityElement(children: .combine)
    }
}
