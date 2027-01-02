import WidgetKit
import AppIntents
import SwiftUI
import CoreLocation

/// Kadran Atölyesi widget'ı: ana ekranda ve kilit ekranında anlık hava durumu. Yönetici: Ali Kıyak
struct WxDay { let name: String; let code: Int; let lo: Int; let hi: Int }

struct WxEntry: TimelineEntry {
    let date: Date
    let city: String
    let temp: Int
    let code: Int
    let day: Bool
    let lo: Int
    let hi: Int
    let days: [WxDay]
    let ok: Bool

    static let sample = WxEntry(date: Date(), city: "Mamak", temp: 3, code: 2, day: true, lo: -2, hi: 5,
                                days: [WxDay(name: "Pzt", code: 3, lo: -1, hi: 2), WxDay(name: "Sal", code: 71, lo: -5, hi: 0), WxDay(name: "Çar", code: 2, lo: -5, hi: -2)], ok: true)
}

enum Wx {
    static func symbol(_ w: Int, _ day: Bool) -> String {
        switch w {
        case 0: return day ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return day ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 65, 82: return "cloud.heavyrain.fill"
        case 61...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        default: return "cloud.bolt.rain.fill"
        }
    }

    static func name(_ w: Int) -> String {
        if w == 0 { return "Açık" }
        if w == 1 { return "Az bulutlu" }
        if w == 2 { return "Parçalı bulutlu" }
        if w == 3 { return "Çok bulutlu" }
        if w == 45 || w == 48 { return "Sisli" }
        if (51...67).contains(w) { return "Yağmurlu" }
        if (71...77).contains(w) { return "Karlı" }
        if (80...82).contains(w) { return "Sağanak" }
        if w == 85 || w == 86 { return "Kar sağanağı" }
        return "Fırtına"
    }

    static func colors(_ w: Int, _ day: Bool) -> [Color] {
        if !day { return [Color(red: 0.03, green: 0.06, blue: 0.18), Color(red: 0.12, green: 0.2, blue: 0.42)] }
        switch w {
        case 0, 1: return [Color(red: 0.08, green: 0.43, blue: 0.9), Color(red: 0.45, green: 0.78, blue: 1)]
        case 2: return [Color(red: 0.16, green: 0.39, blue: 0.78), Color(red: 0.55, green: 0.74, blue: 0.93)]
        case 71...77, 85, 86: return [Color(red: 0.27, green: 0.37, blue: 0.53), Color(red: 0.62, green: 0.72, blue: 0.85)]
        case 95...99: return [Color(red: 0.12, green: 0.08, blue: 0.22), Color(red: 0.4, green: 0.3, blue: 0.52)]
        case 51...67, 80...82: return [Color(red: 0.12, green: 0.18, blue: 0.3), Color(red: 0.33, green: 0.45, blue: 0.6)]
        default: return [Color(red: 0.22, green: 0.27, blue: 0.37), Color(red: 0.52, green: 0.58, blue: 0.68)]
        }
    }
}

/// Widget içinde konum: önce bilinen son konum, yoksa kısa bir istek
final class WidgetLocation: NSObject, CLLocationManagerDelegate {
    private let m = CLLocationManager()
    private var cont: CheckedContinuation<CLLocation?, Never>?

    func get() async -> CLLocation? {
        if let l = m.location, -l.timestamp.timeIntervalSinceNow < 1800 { return l }
        return await withCheckedContinuation { c in
            DispatchQueue.main.async {
                self.cont = c
                self.m.delegate = self
                self.m.desiredAccuracy = kCLLocationAccuracyKilometer
                self.m.requestLocation()
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) { self.finish(self.m.location) }
            }
        }
    }

    private func finish(_ l: CLLocation?) {
        guard let c = cont else { return }
        cont = nil
        c.resume(returning: l)
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) { finish(locs.last) }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) { finish(m.location) }
}

/// Widget'ta yazan yer: "Widget'ı Düzenle"den seçilir
enum PlaceMode: String, AppEnum {
    case ilce, semt, ikisi
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Yer adı"
    static var caseDisplayRepresentations: [PlaceMode: DisplayRepresentation] = [
        .ilce: "İlçe (Mamak)", .semt: "Semt (Kayaş)", .ikisi: "İlçe, semt (Mamak, Kayaş)",
    ]
}

struct WxConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Hava durumu"
    static var description = IntentDescription("Widget'ta yazacak yer adını seç.")
    @Parameter(title: "Yazan yer", default: .ilce) var place: PlaceMode
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WxEntry { .sample }

    func snapshot(for configuration: WxConfig, in context: Context) async -> WxEntry {
        if context.isPreview { return .sample }
        return await Provider.load(configuration.place)
    }

    func timeline(for configuration: WxConfig, in context: Context) async -> Timeline<WxEntry> {
        let e = await Provider.load(configuration.place)
        return Timeline(entries: [e], policy: .after(Date().addingTimeInterval(e.ok ? 30 * 60 : 10 * 60)))
    }

    static func placeName(_ p: CLPlacemark, _ mode: PlaceMode) -> String {
        let ilce = p.subAdministrativeArea ?? p.locality ?? p.administrativeArea ?? "Konum"
        var semt = p.subLocality ?? ""
        for suf in [" Mahallesi", " Mah.", " Mh."] where semt.hasSuffix(suf) { semt = String(semt.dropLast(suf.count)) }
        switch mode {
        case .semt: return semt.isEmpty ? ilce : semt
        case .ikisi: return semt.isEmpty || semt == ilce ? ilce : "\(ilce), \(semt)"
        case .ilce: return ilce
        }
    }

    /// Sıcaklık: altı hava modelinin ortalaması (tek model sabahları Apple'dan 2–3° soğuk kalıyordu). Olmazsa ilk yanıt kalır.
    static let blendModels = ["ecmwf_ifs025", "icon_seamless", "gfs_seamless", "meteofrance_seamless", "ukmo_seamless", "jma_seamless"]
    static func blend(_ j: [String: Any], _ lat: Double, _ lon: Double) async -> [String: Any] {
        let url = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&minutely_15=temperature_2m,apparent_temperature&past_minutely_15=1&forecast_minutely_15=1&daily=temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto&models=", lat, lon) + blendModels.joined(separator: ",")
        guard let u = URL(string: url), let (data, _) = try? await URLSession.shared.data(from: u),
              let b = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return j }
        var out = j
        func avg(_ vals: [Double?]) -> Double? { let v = vals.compactMap { $0 }; return v.count >= 2 ? v.reduce(0, +) / Double(v.count) : nil }
        // çok modelli istekte "current" tek değer döndürüyor; modellerin ayrı değerleri 15 dakikalıkta (son eleman = şimdiki çeyrek)
        if var cur = out["current"] as? [String: Any], let bc = b["minutely_15"] as? [String: Any] {
            for k in ["temperature_2m", "apparent_temperature"] {
                if let a = avg(blendModels.map { (bc["\(k)_\($0)"] as? [Any])?.last as? Double }) { cur[k] = a }
            }
            out["current"] = cur
        }
        if var d = out["daily"] as? [String: Any], let bd = b["daily"] as? [String: Any] {
            for k in ["temperature_2m_max", "temperature_2m_min"] {
                let arrs = blendModels.map { bd["\(k)_\($0)"] as? [Any] ?? [] }
                guard let base = d[k] as? [Double] else { continue }
                d[k] = base.indices.map { i in avg(arrs.map { i < $0.count ? $0[i] as? Double : nil }) ?? base[i] }
            }
            out["daily"] = d
        }
        return out
    }

    static func load(_ mode: PlaceMode = .ilce) async -> WxEntry {
        let fail = WxEntry(date: Date(), city: "Konum yok", temp: 0, code: 3, day: true, lo: 0, hi: 0, days: [], ok: false)
        guard let l = await WidgetLocation().get() else { return fail }
        let url = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto",
                         l.coordinate.latitude, l.coordinate.longitude)
        guard let (data, _) = try? await URLSession.shared.data(from: URL(string: url)!),
              let j0 = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return fail }
        var j = AppleShift.plain(await blend(j0, l.coordinate.latitude, l.coordinate.longitude))
        // Apple derecesi farkı: uygulamadan gelir, widget kendi yanında da saklar
        if let s = TimerLink.degree.read(), !s.isEmpty { UserDefaults.standard.set(s, forKey: "awShift") }
        if let s = UserDefaults.standard.string(forKey: "awShift"), let x = AppleShift.unpack(s) { j = AppleShift.apply(j, x.diff, x.at, x.code, x.was) }
        guard let cur = j["current"] as? [String: Any], let daily = j["daily"] as? [String: Any] else { return fail }
        var city = "Konum"
        if let p = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first {
            city = Provider.placeName(p, mode)
        }
        let codes = daily["weather_code"] as? [Int] ?? []
        let mx = daily["temperature_2m_max"] as? [Double] ?? []
        let mn = daily["temperature_2m_min"] as? [Double] ?? []
        let times = daily["time"] as? [String] ?? []
        let inF = DateFormatter(); inF.dateFormat = "yyyy-MM-dd"
        let outF = DateFormatter(); outF.locale = Locale(identifier: "tr_TR"); outF.dateFormat = "EEE"
        var days: [WxDay] = []
        for d in 1..<min(4, codes.count, mx.count, mn.count, times.count) {
            let n = inF.date(from: times[d]).map { outF.string(from: $0) } ?? ""
            days.append(WxDay(name: n, code: codes[d], lo: Int(mn[d].rounded()), hi: Int(mx[d].rounded())))
        }
        return WxEntry(date: Date(), city: city,
                       temp: Int(((cur["temperature_2m"] as? Double) ?? 0).rounded()),
                       code: cur["weather_code"] as? Int ?? 3,
                       day: ((cur["is_day"] as? Int) ?? 1) == 1,
                       lo: Int((mn.first ?? 0).rounded()), hi: Int((mx.first ?? 0).rounded()),
                       days: days, ok: true)
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: WxEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("\(e.city) \(e.temp)° \(Wx.name(e.code))", systemImage: Wx.symbol(e.code, e.day))
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: Wx.symbol(e.code, e.day)).font(.system(size: 18))
                    Text("\(e.temp)°").font(.system(size: 17, weight: .semibold))
                }
            }
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: Wx.symbol(e.code, e.day)).font(.system(size: 26))
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(e.temp)° \(e.city)").font(.headline).lineLimit(1)
                    Text(Wx.name(e.code)).font(.caption).lineLimit(1)
                    Text("D \(e.lo)° Y \(e.hi)° · \(hm(e.date))").font(.caption2).lineLimit(1)
                }
            }
        case .systemMedium:
            HStack {
                current
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    ForEach(Array(e.days.enumerated()), id: \.offset) { _, d in
                        HStack(spacing: 8) {
                            Text(d.name).frame(width: 34, alignment: .leading)
                            Image(systemName: Wx.symbol(d.code, true)).symbolRenderingMode(.multicolor).frame(width: 24)
                            Text("\(d.lo)° / \(d.hi)°").monospacedDigit()
                        }
                        .font(.subheadline.weight(.medium))
                    }
                }
            }
            .foregroundColor(.white)
        default:
            current.foregroundColor(.white)
        }
    }

    var current: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(e.city).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text("\(e.temp)°").font(.system(size: 40, weight: .medium))
            Spacer(minLength: 0)
            Image(systemName: Wx.symbol(e.code, e.day)).symbolRenderingMode(.multicolor).font(.title3)
            Text(Wx.name(e.code)).font(.caption.weight(.semibold)).lineLimit(1)
            Text("D:\(e.lo)° Y:\(e.hi)°").font(.caption2.weight(.medium)).opacity(0.85)
            if e.ok {
                Label(hm(e.date), systemImage: "arrow.clockwise").font(.system(size: 10, weight: .medium)).opacity(0.7)
                    .labelStyle(.titleAndIcon)
            }
        }
    }

    func hm(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"; return f.string(from: d) }
}

struct KadranWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KadranHava", intent: WxConfig.self, provider: Provider()) { e in
            WidgetView(e: e).containerBackground(for: .widget) {
                LinearGradient(colors: Wx.colors(e.code, e.day), startPoint: .top, endPoint: .bottom)
            }
        }
        .configurationDisplayName("Hava durumu")
        .description("Bulunduğun yerin anlık hava durumu. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct KadranWidgets: WidgetBundle {
    var body: some Widget {
        KadranWidget()
        BatteryLive()
        TimerWidget()
        TimerListWidget()
        TimerOneWidget()
        TimerLive()
        WayWidget()
        WayLive()
        HomeWidget()
        WaterWidget()
        ModeWidgets().body
    }
}

/// Bir pakete en çok on widget sığdığı için yeniler ayrı
struct ModeWidgets: WidgetBundle {
    var body: some Widget {
        ShelfWidget()
        ModeWidget()
        ShiftWidget()
        ShiftLive()
        CarWidget()
        ThemeWidget()
    }
}
