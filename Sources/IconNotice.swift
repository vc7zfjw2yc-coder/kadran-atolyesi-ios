import AppIntents
import SwiftUI

/// Saatin içinde hazır duran bildirim simgeleri. Numaralar Ks Pro'da tek tek denenip fotoğraftan okundu (17.12.2026).
/// Saat kendi resmimizi kabul etmez, yalnız bunlardan biri seçilebilir. Design: Ali Kıyak
enum WatchIcon: String, AppEnum, CaseIterable, Identifiable {
    case mesaj, eposta, takvim, hoparlor
    case whatsapp, instagram, facebook, messenger, telegram, twitter, gmail, linkedin, pinterest
    case snapchat, viber, skype, line, wechat, qq, hangouts

    var id: String { rawValue }
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Saat simgesi"
    static var caseDisplayRepresentations: [WatchIcon: DisplayRepresentation] = [
        .mesaj: "Mesaj balonu", .eposta: "E-posta", .takvim: "Takvim", .hoparlor: "Hoparlör",
        .whatsapp: "WhatsApp", .instagram: "Instagram", .facebook: "Facebook", .messenger: "Messenger",
        .telegram: "Telegram", .twitter: "Twitter", .gmail: "Gmail", .linkedin: "LinkedIn", .pinterest: "Pinterest",
        .snapchat: "Snapchat", .viber: "Viber", .skype: "Skype", .line: "LINE", .wechat: "WeChat", .qq: "QQ", .hangouts: "Hangouts",
    ]
    var name: String { WatchIcon.caseDisplayRepresentations[self].map { String(localized: $0.title) } ?? rawValue }
    var code: UInt8 {
        switch self {
        case .mesaj: return 1
        case .hoparlor: return 2
        case .eposta: return 3
        case .takvim: return 4
        case .wechat: return 7
        case .viber: return 8
        case .snapchat: return 9
        case .whatsapp: return 10
        case .qq: return 11
        case .facebook: return 12
        case .hangouts: return 13
        case .gmail: return 14
        case .messenger: return 15
        case .instagram: return 16
        case .twitter: return 17
        case .linkedin: return 18
        case .line: return 20
        case .skype: return 21
        case .telegram: return 26
        case .pinterest: return 35
        }
    }
}

/// Kestirmeler aynı bildirim için arka arkaya iki kez çalışırsa saate bir kez gitsin (yalnız başarıyla gidenler sayılır)
private enum LastNotice {
    static var key = ""
    static var at = Date.distantPast
}

extension Model {
    /// Bildirimi seçilen simgeyle saate gönderir. Başka gönderim sürüyorsa en çok 20 sn sırasını bekler.
    @MainActor
    func sendIconNotice(_ icon: WatchIcon, _ title: String, _ body: String, once: Bool = false) async -> (Bool, String) {
        guard let id = deviceId else { return (false, "Önce saati seç.") }
        let came = Date()
        let key = "\(icon.rawValue)|\(title)|\(body)".precomposedStringWithCanonicalMapping
        let end = came.addingTimeInterval(20)
        while busy || up.busy {
            if Date() > end {
                Model.keepLog("Simgeli bildirim gitmedi: başka gönderim sürüyordu")
                return (false, "Saate başka bir şey gönderiliyordu, bildirim gitmedi.")
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        if once, LastNotice.key == key, came.timeIntervalSince(LastNotice.at) < 8 {
            Model.keepLog("Simgeli bildirim (\(icon.name)): aynısı az önce gitti, tekrar gönderilmedi")
            return (true, "Aynı bildirim az önce gönderildi.")
        }
        busy = true
        up.keep(id: id)
        let r: (Bool, String) = await withCheckedContinuation { c in
            up.upload(id: id, file: nil, faceId: 0, notice: (title, body), noticeApp: icon.code) { ok, t in c.resume(returning: (ok, t)) }
        }
        busy = false
        if r.0 { LastNotice.key = key; LastNotice.at = came }
        // bildirimin içeriği günlüğe yazılmaz
        Model.keepLog("Simgeli bildirim (\(icon.name)): " + (r.0 ? "gönderildi" : r.1))
        return r
    }
}

/// iOS 27 Kestirmeler: "bildirim alınca" otomasyonunda kullanılır, bildirimin başlığı ve metni bağlanır
struct SendIconNoticeIntent: AppIntent {
    static var title: LocalizedStringResource = "Bildirimi simgeyle saate gönder"
    static var description = IntentDescription("Gelen bildirimi saate seçtiğin hazır simgeyle gönderir. \"Bildirim alınca\" otomasyonunda kullan.")
    static var openAppWhenRun = false

    @Parameter(title: "Simge", default: .mesaj) var icon: WatchIcon
    @Parameter(title: "Başlık", default: "sahibinden") var title: String
    @Parameter(title: "Metin", default: "Yeni bildirim") var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$icon) simgesiyle saate gönder: \(\.$title), \(\.$text)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines), b = text.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = await Model.shared.sendIconNotice(icon, t.isEmpty ? "Bildirim" : t, b.isEmpty ? "Yeni bildirim" : b, once: true)
        return .result()
    }
}

struct IconNoticeRow: View {
    @ObservedObject var m: Model
    @AppStorage("iconNoticeTry") private var raw = WatchIcon.mesaj.rawValue
    @State private var msg = ""
    @State private var tour = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Simge")
                Spacer()
                Picker("Simge", selection: $raw) { ForEach(WatchIcon.allCases) { Text($0.name).tag($0.rawValue) } }.labelsHidden()
            }
            Button("Dene: saate sahibinden bildirimi gönder") {
                msg = "Gönderiliyor…"
                let icon = WatchIcon(rawValue: raw) ?? .mesaj
                Task { @MainActor in
                    let r = await m.sendIconNotice(icon, "sahibinden", "Deneme bildirimi")
                    msg = r.0 ? "Gönderildi, saate bak." : r.1
                }
            }
            .buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Kendiliğinden çalışması için iOS 27 gerekir. Kestirmeler'de \"bildirim alınca\" otomasyonu kur, uygulama olarak sahibinden'i seç. Eylem olarak \"Bildirimi simgeyle saate gönder\"i ekle; Başlık ve Metin kutularına bildirimin başlığını ve metnini bağla.")
                .font(.footnote).foregroundColor(.gray)
            Text("Aynı bildirim hoparlör simgesiyle de gelirse: iPhone'da Ayarlar › Bildirimler › o uygulama, Kilitli Ekran ve Bildirim Merkezi tiklerini kaldır, Başlıklar açık kalsın.")
                .font(.footnote).foregroundColor(.gray)
            DisclosureGroup("Bütün simge numaralarını dene", isExpanded: $tour) { IconTourRow(m: m).padding(.top, 8) }.font(.subheadline)
        }
    }
}
