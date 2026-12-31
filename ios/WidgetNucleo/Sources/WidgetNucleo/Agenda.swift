import Foundation

/// Uma linha do calendário.
struct LinhaDaAgenda: Equatable {
    enum Tipo: Equatable {
        case missao(id: Int, atrasada: Bool)
        case evento(cor: UInt32)
    }

    let tipo: Tipo
    let titulo: String
    /// O que vai à direita: hora, "dia todo", "atraso" ou vazio.
    let quando: String
}

/// O que o calendário mostra num certo instante: escolhe o dia, tira o que já
/// acabou e decide o que cabe.
struct Agenda: Equatable {
    /// "qua".
    let semana: String
    let dia: Int
    /// Frase no lugar da lista de hoje, quando ela está vazia.
    let fraseDeHoje: String?
    let hoje: [LinhaDaAgenda]
    let maisHoje: Int
    let amanha: [LinhaDaAgenda]
    /// O que vai ao lado da palavra "amanhã": "livre", "3 itens", "mais 2" ou
    /// vazio. `nil`: não há lugar para amanhã, ou não se sabe nada dele.
    let resumoDeAmanha: String?

    /// `nil` quando a resposta é velha e não fala do dia de `agora`.
    init?(_ resposta: RespostaCalendario, em agora: Date, calendario: Calendar = .current) {
        guard let posicao = resposta.dias.firstIndex(where: { $0.data == Self.chave(agora, calendario) }) else {
            return nil
        }
        let diaDeHoje = resposta.dias[posicao]
        let seguinte = resposta.dias.dropFirst(posicao + 1).first

        let linhasDeHoje = Self.linhas(diaDeHoje, depoisDe: Self.relogio(agora, calendario))
        let linhasDeAmanha = seguinte.map { Self.linhas($0) } ?? []
        let foraDeHoje = diaDeHoje.eventosDeFora + diaDeHoje.missoesDeFora
        let foraDeAmanha = seguinte.map { $0.eventosDeFora + $0.missoesDeFora } ?? 0

        semana = Self.nomeDoDia(agora, calendario)
        dia = calendario.component(.day, from: agora)
        fraseDeHoje = linhasDeHoje.isEmpty
            ? (calendario.component(.hour, from: agora) < 12 ? "Dia livre" : "Nada mais hoje")
            : nil

        let totalDeHoje = linhasDeHoje.count + foraDeHoje
        let totalDeAmanha = linhasDeAmanha.count + foraDeAmanha
        let cabe = Self.divisao(hoje: totalDeHoje, amanha: totalDeAmanha)
        hoje = Array(linhasDeHoje.prefix(cabe.hoje))
        maisHoje = totalDeHoje - hoje.count
        amanha = Array(linhasDeAmanha.prefix(cabe.amanha ?? 0))
        resumoDeAmanha = seguinte == nil || cabe.amanha == nil
            ? nil
            : Self.resumo(total: totalDeAmanha, mostrados: amanha.count)
    }

    /// Os instantes em que um evento de hoje acaba. O widget prepara uma versão
    /// para cada um, então o evento some na hora, sem consultar o servidor.
    static func fins(_ resposta: RespostaCalendario, de agora: Date, calendario: Calendar = .current) -> [Date] {
        guard let dia = resposta.dias.first(where: { $0.data == chave(agora, calendario) }) else { return [] }
        return dia.eventos
            .compactMap { saida(do: $0) }
            .compactMap { minutos in
                calendario.date(bySettingHour: minutos / 60, minute: minutos % 60, second: 0, of: agora)
            }
            .filter { $0 > agora }
    }

    // MARK: - O que cabe

    /// A lista tem lugar para cinco linhas, e a palavra "amanhã" ocupa uma. Hoje
    /// vem primeiro; `amanha` nulo quer dizer que nem a palavra coube.
    private static func divisao(hoje: Int, amanha: Int) -> (hoje: Int, amanha: Int?) {
        switch hoje {
        case 0: return (0, 3)
        case 1...4: return (hoje, 4 - hoje)
        case 5 where amanha == 0: return (5, nil)
        default: return (4, nil)
        }
    }

    private static func resumo(total: Int, mostrados: Int) -> String {
        if total == 0 { return "livre" }
        if mostrados == 0 { return total == 1 ? "1 item" : "\(total) itens" }
        return total > mostrados ? "mais \(total - mostrados)" : ""
    }

    // MARK: - Linhas

    /// Atrasadas primeiro, depois o que não tem hora, depois pela hora.
    private static func linhas(_ dia: RespostaCalendario.Dia, depoisDe agora: Int? = nil) -> [LinhaDaAgenda] {
        let missoes = dia.missoes.map { missao -> (ordem: Int, linha: LinhaDaAgenda) in
            let ordem = missao.atrasada ? -2 : minutos(missao.hora) ?? -1
            let quando = missao.atrasada ? "atraso" : horaCurta(missao.hora)
            return (ordem, LinhaDaAgenda(tipo: .missao(id: missao.id, atrasada: missao.atrasada), titulo: missao.titulo, quando: quando))
        }
        let eventos = dia.eventos
            .filter { evento in
                guard let agora, let fim = saida(do: evento) else { return true }
                return agora < fim
            }
            .map { evento -> (ordem: Int, linha: LinhaDaAgenda) in
                let semHora = evento.diaTodo || evento.inicio == nil
                let titulo = evento.titulo.flatMap { $0.isEmpty ? nil : $0 } ?? "Sem título"
                return (
                    semHora ? -1 : minutos(evento.inicio) ?? -1,
                    LinhaDaAgenda(tipo: .evento(cor: cor(evento.cor)), titulo: titulo, quando: semHora ? "dia todo" : horaCurta(evento.inicio))
                )
            }
        return (missoes + eventos).enumerated()
            .sorted { ($0.element.ordem, $0.offset) < ($1.element.ordem, $1.offset) }
            .map(\.element.linha)
    }

    /// Minuto do dia em que o evento deixa de aparecer, com a mesma regra do
    /// servidor (`_event_still_active`). `nil`: fica até a meia-noite.
    private static func saida(do evento: RespostaCalendario.Evento) -> Int? {
        if evento.diaTodo { return nil }
        guard let fim = minutos(evento.fim) else { return minutos(evento.inicio) }
        if let inicio = minutos(evento.inicio), fim < inicio { return nil }
        return fim
    }

    // MARK: - Datas e horas

    /// O dia no formato do servidor, `AAAA-MM-DD`.
    static func chave(_ data: Date, _ calendario: Calendar = .current) -> String {
        let partes = calendario.dateComponents([.year, .month, .day], from: data)
        return String(format: "%04d-%02d-%02d", partes.year ?? 0, partes.month ?? 0, partes.day ?? 0)
    }

    private static func relogio(_ data: Date, _ calendario: Calendar) -> Int {
        let partes = calendario.dateComponents([.hour, .minute], from: data)
        return (partes.hour ?? 0) * 60 + (partes.minute ?? 0)
    }

    /// O app é sempre em português, seja qual for o idioma do iPhone.
    private static func nomeDoDia(_ data: Date, _ calendario: Calendar) -> String {
        ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"][calendario.component(.weekday, from: data) - 1]
    }

    private static func minutos(_ hora: String?) -> Int? {
        let partes = hora?.split(separator: ":").compactMap { Int($0) } ?? []
        return partes.count >= 2 ? partes[0] * 60 + partes[1] : nil
    }

    /// "09:05" vira "9:05".
    private static func horaCurta(_ hora: String?) -> String {
        guard let minutos = minutos(hora) else { return "" }
        return String(format: "%d:%02d", minutos / 60, minutos % 60)
    }

    private static func cor(_ hex: String) -> UInt32 {
        let digitos = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        return digitos.count == 6 ? UInt32(digitos, radix: 16) ?? Paleta.azul : Paleta.azul
    }
}
