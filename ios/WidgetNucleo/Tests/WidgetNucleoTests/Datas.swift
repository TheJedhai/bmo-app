import Foundation

extension Calendar {
    static var deBrasilia: Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(secondsFromGMT: -3 * 60 * 60)!
        return calendario
    }
}

extension Date {
    /// "2026-12-30 09:00", no horário de Brasília.
    static func em(_ texto: String) -> Date {
        let leitor = DateFormatter()
        leitor.locale = Locale(identifier: "en_US_POSIX")
        leitor.timeZone = Calendar.deBrasilia.timeZone
        leitor.dateFormat = "yyyy-MM-dd HH:mm"
        return leitor.date(from: texto)!
    }
}
