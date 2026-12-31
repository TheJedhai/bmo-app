/// Corpo de `GET /api/v1/widget/calendar`: hoje e amanhã.
struct RespostaCalendario: Equatable, Decodable {
    let dias: [Dia]

    struct Dia: Equatable, Decodable {
        /// `AAAA-MM-DD`.
        let data: String
        let eventos: [Evento]
        let eventosDeFora: Int
        let missoes: [Missao]
        let missoesDeFora: Int

        private enum CodingKeys: String, CodingKey {
            case data = "date"
            case eventos = "events"
            case eventosDeFora = "events_omitted"
            case missoes = "tasks"
            case missoesDeFora = "tasks_omitted"
        }
    }

    struct Evento: Equatable, Decodable {
        let titulo: String?
        let diaTodo: Bool
        /// `HH:MM`, no fuso da casa.
        let inicio: String?
        let fim: String?
        /// `#RRGGBB`, a cor do calendário.
        let cor: String

        private enum CodingKeys: String, CodingKey {
            case titulo = "title"
            case diaTodo = "all_day"
            case inicio = "start_time"
            case fim = "end_time"
            case cor = "color"
        }
    }

    struct Missao: Equatable, Decodable {
        let id: Int
        let titulo: String
        let hora: String?
        let atrasada: Bool

        private enum CodingKeys: String, CodingKey {
            case id = "task_id"
            case titulo = "title"
            case hora = "due_time"
            case atrasada = "is_overdue"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case dias = "days"
    }
}
