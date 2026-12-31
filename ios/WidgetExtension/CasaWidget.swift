import AppIntents
import SwiftUI
import WidgetKit

/// A casa em corte: cada cômodo é uma luz, e tocar nele acende ou apaga.
struct CasaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: NomeDoWidget.casa, provider: CasaProvider()) { CasaView(versao: $0) }
            .configurationDisplayName("Casa")
            .description("Acenda e apague as luzes tocando nos cômodos.")
            .supportedFamilies([.systemSmall])
            .contentMarginsDisabled()
    }
}

struct CasaVersao: TimelineEntry {
    let date: Date
    let resposta: RespostaLuzes?
    var semResposta = false
    var aviso: String?

    static var exemplo: CasaVersao {
        CasaVersao(date: .now, resposta: RespostaLuzes(total: 4, luzes: [
            Luz(nome: "Sala", acesa: true),
            Luz(nome: "Cozinha", acesa: false),
            Luz(nome: "Quarto", acesa: true),
            Luz(nome: "Escritório", acesa: false),
        ]))
    }
}

struct CasaProvider: TimelineProvider {
    func placeholder(in context: Context) -> CasaVersao { .exemplo }

    func getSnapshot(in context: Context, completion: @escaping (CasaVersao) -> Void) {
        completion(.exemplo)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CasaVersao>) -> Void) {
        Task {
            let leitura: Leitura<RespostaLuzes> = await Memoria.ler("/api/v1/widget/lights")
            let agora = Date()
            let resposta = leitura.resposta?.aplicando(Memoria.pedidoDeLuz, em: agora)
            let vazia = resposta?.luzes.isEmpty == true ? "Nenhuma luz encontrada" : nil
            completion(LinhaDoTempo.montar(
                de: agora,
                recado: Memoria.tirarRecado(de: NomeDoWidget.casa),
                aviso: leitura.aviso ?? vazia,
                atualizarEm: agora.addingTimeInterval(15 * 60)
            ) { data, aviso in
                CasaVersao(date: data, resposta: resposta, semResposta: leitura.semResposta, aviso: aviso)
            })
        }
    }
}

/// Roda dentro da extensão, sem abrir o app.
///
/// `SetValueIntent` é exigência do `Toggle`: com `AppIntent` simples o botão
/// vira o símbolo de proibido. E o widget não preenche parâmetros, então a luz
/// e o estado desejado já vão prontos na criação.
struct AlternarLuz: SetValueIntent {
    static let title: LocalizedStringResource = "Acender ou apagar luz"

    @Parameter(title: "Luz") var nome: String
    @Parameter(title: "Acesa") var value: Bool

    init() {}

    init(nome: String, acender: Bool) {
        self.nome = nome
        value = acender
    }

    func perform() async throws -> some IntentResult {
        defer { WidgetCenter.shared.reloadTimelines(ofKind: NomeDoWidget.casa) }
        do {
            // Diz o estado desejado em vez de "inverter": se o widget estiver
            // atrasado, o toque ainda faz o que a pessoa viu.
            try await Servidor.enviar("/api/v1/lights/\(Servidor.trecho(nome))/\(value ? "on" : "off")")
        } catch {
            Memoria.deixarRecado("\(nome) não respondeu", para: NomeDoWidget.casa)
            throw error
        }
        Memoria.pedidoDeLuz = PedidoDeLuz(nome: nome, acesa: value, enviado: Date())
        // A lâmpada confirma um pouco depois do comando; esperar aqui faz a
        // leitura seguinte já vir certa quase sempre.
        try? await Task.sleep(for: .milliseconds(800))
        return .result()
    }
}

// MARK: - Desenho

struct CasaView: View {
    let versao: CasaVersao
    @Environment(\.widgetRenderingMode) private var modo

    private static let ceuSemResposta: UInt32 = 0x4B555C

    var body: some View {
        let ceu = Ceu(em: versao.date)
        Palco(largura: 158, altura: 158) { escala in
            PixelImagem(grade: CenaCasa.fachada(ceu), escala: escala)
            comodos(escala)
            if let aviso = versao.aviso {
                Placa(texto: aviso, escala: escala)
                    .padding(.bottom, 3 * escala)
                    .frame(width: 158 * escala, height: 158 * escala, alignment: .bottom)
            }
        }
        .widgetURL(URL(string: "bmo://go/casa"))
        .containerBackground(for: .widget) {
            Color(rgb: versao.semResposta ? Self.ceuSemResposta : ceu.cor)
        }
    }

    private func comodos(_ escala: CGFloat) -> some View {
        let parede = PixelImagem.celula * escala
        let andares = versao.resposta.map { CenaCasa.andares($0.luzes, total: $0.total) } ?? []
        return VStack(alignment: .leading, spacing: parede) {
            ForEach(Array(andares.enumerated()), id: \.offset) { _, andar in
                HStack(spacing: parede) {
                    ForEach(Array(andar.enumerated()), id: \.offset) { _, comodo in
                        ComodoView(comodo: comodo, escala: escala, textoBranco: modo == .accented)
                    }
                }
            }
        }
        .padding(.leading, CGFloat(CenaCasa.origem.x) * parede)
        .padding(.top, CGFloat(CenaCasa.origem.y) * parede)
    }
}

private struct ComodoView: View {
    let comodo: Comodo
    let escala: CGFloat
    let textoBranco: Bool

    var body: some View {
        switch comodo.conteudo {
        case .luz(let luz, _):
            Toggle(isOn: luz.acesa, intent: AlternarLuz(nome: luz.nome, acender: !luz.acesa)) {
                Text(luz.nome)
            }
            .toggleStyle(EstiloDeComodo(comodo: comodo, escala: escala, textoBranco: textoBranco))
        case .mais(let quantas):
            InteriorView(comodo: comodo, acesa: false, escala: escala, textoBranco: textoBranco) {
                Text("mais \(quantas)")
            }
        }
    }
}

/// O cômodo inteiro é o botão. O sistema chama `makeBody` com o estado novo
/// assim que a pessoa toca, então a luz acende no desenho antes de o servidor
/// responder. O estilo padrão e o `.tint` não funcionam em widget.
private struct EstiloDeComodo: ToggleStyle {
    let comodo: Comodo
    let escala: CGFloat
    let textoBranco: Bool

    func makeBody(configuration: Configuration) -> some View {
        InteriorView(comodo: comodo, acesa: configuration.isOn, escala: escala, textoBranco: textoBranco) {
            configuration.label
        }
        .contentShape(Rectangle())
    }
}

private struct InteriorView<Nome: View>: View {
    let comodo: Comodo
    let acesa: Bool
    let escala: CGFloat
    let textoBranco: Bool
    @ViewBuilder let nome: Nome

    var body: some View {
        let grande = comodo.ocupaACasa
        let tamanho: CGFloat = grande ? 27 : 17
        ZStack(alignment: .topLeading) {
            PixelImagem(grade: CenaCasa.interior(comodo, acesa: acesa, textoBranco: textoBranco), escala: escala)
            VStack(alignment: .leading, spacing: 0) {
                nome
                    .font(.pixel(tamanho * escala))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    // Folga na altura: justo demais, o texto encolheria.
                    .frame(height: tamanho * 1.2 * escala, alignment: .top)
                if grande {
                    Text(acesa ? "acesa" : "apagada")
                        .font(.corpo(13 * escala))
                }
            }
            .foregroundStyle(Color(rgb: acesa ? Paleta.tinta : Paleta.cremeSuave))
            .padding(.leading, 5 * escala)
            .padding(.trailing, 2 * escala)
            .padding(.top, 1 * escala)
        }
        .frame(
            width: CGFloat(comodo.largura) * PixelImagem.celula * escala,
            height: CGFloat(comodo.altura) * PixelImagem.celula * escala,
            alignment: .topLeading
        )
    }
}
