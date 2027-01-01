import AppIntents
import SwiftUI
import UIKit
import WidgetKit

/// Kestirmeler Apple Hava Durumu'nun derecesini buraya verir; saat ve widget o dereceyi gösterir. Yönetici: Ali Kıyak
enum AppleWx {
    private static var ud: UserDefaults { .standard }
    static var temp: Double? { ud.object(forKey: "awTemp") as? Double }
    static var at: Date? { ud.object(forKey: "awAt") as? Date }

    /// "3°C ve Çok Bulutlu", "−2 °C", "37°F" ya da yalnız "3"
    static func parse(_ s: String) -> Double? {
        let t = s.replacingOccurrences(of: "\u{2212}", with: "-").replacingOccurrences(of: ",", with: ".")
        func find(_ p: String) -> String? { t.range(of: p, options: .regularExpression).map { String(t[$0]) } }
        guard let hit = find("-?[0-9]+([.][0-9]+)?\\s*°") ?? find("-?[0-9]+([.][0-9]+)?"),
              let v = Double(hit.replacingOccurrences(of: "°", with: "").trimmingCharacters(in: .whitespaces)) else { return nil }
        let c = find("°\\s*F") != nil ? (v - 32) / 1.8 : v
        return c > -60 && c < 60 ? c : nil
    }
    static func take(_ v: Double, _ code: Int?) { ud.set(v, forKey: "awTemp"); ud.set(code ?? -1, forKey: "awCode"); ud.set(Date(), forKey: "awAt") }
    private static var code: Int { ud.object(forKey: "awCode") as? Int ?? -1 }
    private static var was: Int { ud.object(forKey: "awWas") as? Int ?? -1 }

    /// Hava her alındığında: yeni Apple derecesi geldiyse fark ölçülür, sonra uygulanır
    static func adjust(_ j0: [String: Any]) -> [String: Any] {
        let j = AppleShift.plain(j0)
        guard let a = temp, let at = at else { return j }
        if ud.object(forKey: "awDiffAt") as? Date != at {
            guard Date().timeIntervalSince(at) < 2700, let raw = ((j["current"] as? [String: Any])?["temperature_2m"] as? NSNumber)?.doubleValue else { return j }
            let diff = max(-8, min(8, a - raw))
            ud.set(((j["current"] as? [String: Any])?["weather_code"] as? NSNumber)?.intValue ?? -1, forKey: "awWas")
            ud.set(diff, forKey: "awDiff"); ud.set(at, forKey: "awDiffAt")
            TimerLink.degree.write(AppleShift.pack(diff, at, code, was))
            let line = String(format: "Apple derecesi %.0f°, bizimki %.1f°: fark uygulandı", a, raw)
            DispatchQueue.main.async { Model.keepLog(line); WidgetCenter.shared.reloadTimelines(ofKind: "KadranHava") }
        }
        return AppleShift.apply(j, ud.double(forKey: "awDiff"), at, code, was)
    }
    /// Uygulama yeniden başlayınca widget'ın okuyacağı değer yeniden yazılır
    static func share() { if let t = ud.object(forKey: "awDiffAt") as? Date { TimerLink.degree.write(AppleShift.pack(ud.double(forKey: "awDiff"), t, code, was)) } }
}

struct AppleDegreeIntent: AppIntent {
    static var title: LocalizedStringResource = "Apple derecesini al"
    static var description = IntentDescription("Apple Hava Durumu'nun derecesini Kadran Atölyesi'ne verir, saat de o dereceyi gösterir. Hava durumu eyleminin altına ekle.")
    static var openAppWhenRun = false
    @Parameter(title: "Hava durumu", inputConnectionBehavior: .connectToPreviousIntentResult) var text: String
    static var parameterSummary: some ParameterSummary { Summary("Apple derecesini al: \(\.$text)") }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let v = AppleWx.parse(text) else {
            Model.keepLog("Apple derecesi okunamadı: " + String(text.prefix(60)))
            return .result(dialog: "Derece okunamadı. Hava durumu eylemi bu eylemin hemen üstünde olmalı.")
        }
        AppleWx.take(v, AppleShift.code(text))
        Model.keepLog("Apple'dan gelen: " + String(text.prefix(60)))
        let m = Model.shared
        guard m.deviceId != nil, !m.busy else { return .result(dialog: "Apple derecesi alındı: \(Int(v.rounded()))°. Saate birazdan gider.") }
        var bt = UIBackgroundTaskIdentifier.invalid
        bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt); bt = .invalid }
        m.sendWeather()
        // gönderim bitene kadar uygulama uyanık kalsın
        for _ in 0..<20 { try? await Task.sleep(nanoseconds: 1_000_000_000); if !m.busy { break } }
        if bt != .invalid { UIApplication.shared.endBackgroundTask(bt) }
        return .result(dialog: "Apple derecesi alındı: \(Int(v.rounded()))°.")
    }
}

/// Hava ve güncelleme › Apple derecesi
struct AppleWxPage: View {
    static var note: String {
        guard let t = AppleWx.temp, let at = AppleWx.at else { return "Kurulmadı" }
        return "\(Int(t.rounded()))° · " + (Calendar.current.isDateInToday(at) ? "" : at.formatted(.dateTime.day().month().locale(Locale(identifier: "tr_TR"))) + " ") + HealthUI.hm(at)
    }
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(.system(size: 15, weight: .bold)).foregroundColor(.white).frame(width: 26, height: 26).background(Circle().fill(Color.blue))
            Text(t).font(.system(size: 16)).fixedSize(horizontal: false, vertical: true)
        }.padding(.vertical, 3)
    }
    var body: some View {
        Form {
            Section {
                HStack { Text("Son gelen"); Spacer(); Text(Self.note).foregroundColor(.gray) }
            } footer: { Text("Saatteki derece Apple Hava Durumu ile aynı olur. Bir sonraki gelişe kadar aradaki farkı kendisi korur.") }
            Section {
                step(1, "Kestirmeler uygulamasını aç, alttan Otomasyon'a geç, + işaretine bas.")
                step(2, "Günün Saati'ni seç. Saati yaz, Günlük ve Hemen Çalıştır'ı işaretle.")
                step(3, "Yeni boş otomasyon seç. Arama yerine \"hava\" yaz, şu anki hava durumunu alan eylemi ekle.")
                step(4, "Altına \"Apple derecesini al\" eylemini ekle. Bitti'ye bas.")
                Button("Kestirmeler'i aç") { if let u = URL(string: "shortcuts://") { UIApplication.shared.open(u) } }
            } header: { Text("Bir kez kur") } footer: { Text("Günde birkaç kez gelsin istersen aynısını başka saatler için de kur: 08:00, 12:00, 16:00, 20:00 yeter.") }
        }
        .navigationTitle("Apple derecesi").navigationBarTitleDisplayMode(.inline)
    }
}
