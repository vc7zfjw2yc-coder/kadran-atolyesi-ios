import AppIntents
import Foundation

/// Siri / Kestirmeler: saate sayaç kur. Başlarken ve bitince saate mesaj gider, telefonun bildirimi de yedek kalır.
/// Yönetici: Ali Kıyak
struct WatchTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Saate sayaç kur"
    static var description = IntentDescription("Sayaç başlatır. Saate bitiş saati yazılır, süre dolunca saate \"Süre doldu\" gelir.")
    static var openAppWhenRun = false

    @Parameter(title: "Dakika", requestValueDialog: "Kaç dakika?") var minutes: Int

    static var parameterSummary: some ParameterSummary { Summary("Saate \(\.$minutes) dakikalık sayaç kur") }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let n = max(1, min(minutes, 24 * 60))
        let m = Model.shared
        m.startTimer(minutes: n)
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let end = f.string(from: Date().addingTimeInterval(Double(n) * 60))
        _ = await m.sendIconNotice(.takvim, "Sayaç", "\(n) dakika, \(end)'de biter")
        return .result(dialog: IntentDialog(stringLiteral: "\(n) dakikalık sayaç başladı, \(end)'de biter."))
    }
}

struct StopWatchTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Sayacı durdur"
    static var description = IntentDescription("Kurulan sayacı iptal eder.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let had = Model.shared.timerEnd != nil
        Model.shared.cancelTimer()
        if had { _ = await Model.shared.sendIconNotice(.takvim, "Sayaç", "Sayaç durduruldu") }
        return .result(dialog: IntentDialog(stringLiteral: had ? "Sayaç durduruldu." : "Çalışan sayaç yok."))
    }
}
