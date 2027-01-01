import Foundation

/// Gökyüzü saate ve havaya göre değişen kadranlar: gökyüzü değişince ya da listede olmayan bir semtte kalınınca
/// kadran arka planda bir kez kendisi yüklenir. Gökyüzü hava 4'te gökyüzü yüklemesiz değişir, burada yer almaz.
enum SkyAuto {
    private static var ud: UserDefaults { .standard }
    /// Ayar: "Gökyüzü kendiliğinden değişsin"
    static var enabled: Bool {
        get { ud.object(forKey: "skyAuto") as? Bool ?? true }
        set { ud.set(newValue, forKey: "skyAuto") }
    }
    static func covers(_ name: String?) -> Bool {
        guard let n = name, n != LiveSky.faceName else { return false }
        return SkyHours.kind(n) != nil || n == RainModular.name || n == TrioFace.ring || CityFace.list.contains(n) || n == GlassWx.full
    }
    /// Saatteki kadran bu yolla mı yenilensin. Seçilen kadran daha saate gönderilmediyse kendiliğinden yüklenmez.
    static var on: Bool {
        let t = Model.shared.d.template
        return enabled && covers(Gallery.name(t)) && ud.object(forKey: "faceTpl") as? Int == t
    }

    /// Gökyüzünün görünüşü: hava grubu, gece / gündüz, alacakaranlık
    static func key(_ template: Int) -> String {
        if Gallery.name(template) == GlassWx.full { return "canlı" }   // resmi ve yazısı saatte kendisi değişir
        let c = ud.object(forKey: "cCode") as? Int ?? 2
        let g: Int
        switch c {
        case 0: g = 0
        case 1, 2: g = 1
        case 3: g = 3
        case 45, 48: g = 45
        case 51...67, 80...82: g = 61
        case 71...77, 85, 86: g = 71
        default: g = 95
        }
        // alacakaranlık ayrı akşam gökyüzü olan kadranlarda görünür
        let twi = WeatherFetcher.twilightNow && SkyHours.kind(Gallery.name(template) ?? "") != .dayNight
        return "\(g)-\(WeatherFetcher.dayNow)-\(twi)"
    }

    /// Hava ekranı: saatlik tahmin kadrana çizili (6 saat). 3 saatte bir kadran yenilenir ki en az 3'ü güncel kalsın.
    /// Uygulamaya girince de aynı kural: 3 saat dolmadıysa yeniden yüklenmez.
    static let hourly: Set<String> = ["Hava ekranı", "Liquid Glass saatlik", "Liquid Glass hava ekranı", "Liquid Glass modüler tahmin", RainModular.name, TrioFace.ring, CityFace.night, CityFace.dusk, CityFace.castle, CityFace.tomb, GlassWx.full]
    static var hoursOld: Bool {
        guard hourly.contains(Gallery.name(Model.shared.d.template) ?? ""),
              let last = ud.object(forKey: "lastFace") as? Date else { return false }
        // kadran derecesiz ("--") gittiyse dereceler gelince 3 saat beklenmez
        if ud.bool(forKey: "faceNoHours"), WeatherFetcher.hoursReady { return true }
        return Date().timeIntervalSince(last) >= 3 * 3600
    }

    /// Dakikalık kontrol
    static func tick() {
        guard on, !FaceAlert.blocking, !FaceAlert.restoring else { return }
        // gece 00–06 arası saate bakılmadığı için arka planda yüklenmez, 06:00'da bir kez yenilenir
        if hoursOld, Calendar.current.component(.hour, from: Date()) >= 6, !ud.bool(forKey: "facePending") {
            Model.keepLog("Saatlik tahmin eskidi: kadran kendiliğinden yenilenecek")
            ud.set(true, forKey: "facePending")
            return
        }
        guard !ud.bool(forKey: "facePending"), let old = ud.string(forKey: "skyAutoFace") else { return }
        guard old != key(Model.shared.d.template) else { return }
        FaceSame.pend("Gökyüzü değişti: kadran kendiliğinden yenilenecek")
    }
}
