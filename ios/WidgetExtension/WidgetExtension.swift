import SwiftUI
import WidgetKit

@main
struct BMOWidgetBundle: WidgetBundle {
    var body: some Widget {
        CasaWidget()
        CalendarioWidget()
        JardimWidget()
    }
}

/// Não mudar: é por estes nomes que o iPhone reconhece os widgets já colocados
/// na tela de início. Os dois primeiros vêm da versão antiga.
enum NomeDoWidget {
    static let casa = "LightsWidget"
    static let calendario = "CalendarWidget"
    static let jardim = "HabitsWidget"
}
