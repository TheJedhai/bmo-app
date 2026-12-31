/// Como a flor de um hábito está hoje. O valor é o sufixo do desenho.
enum EstadoDaFlor: String {
    case broto = "B"
    case meio = "M"
    case aberta = ""
}

/// Hábito com o estado do dia: um item de `GET /api/v1/habits/today`.
struct Habito: Equatable, Decodable, Identifiable {
    let id: Int
    let titulo: String
    let vezesPorDia: Int
    let valeHoje: Bool
    let vezes: Int
    let pulado: Bool

    var feito: Bool { vezes >= vezesPorDia }

    var flor: EstadoDaFlor {
        if feito { return .aberta }
        return vezes > 0 ? .meio : .broto
    }

    /// De 0 a 1: quanto do hábito já foi feito hoje.
    var progresso: Double {
        vezesPorDia > 0 ? min(1, Double(vezes) / Double(vezesPorDia)) : 0
    }

    /// Texto embaixo do nome. Vazio para o que é uma vez por dia e não foi feito.
    var situacao: String {
        if pulado { return "pulado" }
        if vezesPorDia > 1 { return "\(vezes) de \(vezesPorDia)" }
        return feito ? "feito" : ""
    }

    /// O hábito depois de marcar mais uma vez.
    var comMaisUma: Habito {
        Habito(
            id: id,
            titulo: titulo,
            vezesPorDia: vezesPorDia,
            valeHoje: valeHoje,
            vezes: min(vezes + 1, vezesPorDia),
            pulado: false
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case titulo = "title"
        case vezesPorDia = "times_per_day"
        case valeHoje = "scheduled"
        case vezes = "count"
        case pulado = "skipped"
    }
}

/// O jardim do dia, com as mesmas contas do `jardimProvider` do app.
struct Jardim: Equatable {
    /// Os hábitos que viram flor: os primeiros da lista que valem hoje.
    let comFlor: [Habito]
    /// Parte do dia feita, contando todos os hábitos de hoje menos os pulados.
    let progresso: Double

    init(_ habitos: [Habito]) {
        let hoje = habitos.filter(\.valeHoje)
        let contam = hoje.filter { !$0.pulado }
        comFlor = Array(hoje.prefix(CenaJardim.canteiros))
        progresso = contam.isEmpty ? 0 : contam.map(\.progresso).reduce(0, +) / Double(contam.count)
    }
}
