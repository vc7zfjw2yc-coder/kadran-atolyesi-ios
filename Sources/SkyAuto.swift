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
        return SkyHours.kind(n) != nil
    }
    /// Saatteki kadran bu yolla mı yenilensin. Seçilen kadran daha saate gönderilmediyse kendiliğinden yüklenmez.
    static var on: Bool {
        let t = Model.shared.d.template
        return enabled && covers(Gallery.name(t)) && ud.object(forKey: "faceTpl") as? Int == t
    }

    /// Gökyüzünün görünüşü: hava grubu, gece / gündüz, alacakaranlık
    static func key(_ template: Int) -> String {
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
        // alacakaranlık yalnız açık ve parçalı havada, ayrı akşam gökyüzü olan kadranlarda görünür
        let twi = g <= 1 && WeatherFetcher.twilightNow && SkyHours.kind(Gallery.name(template) ?? "") != .dayNight
        return "\(g)-\(WeatherFetcher.dayNow)-\(twi)"
    }

    /// Dakikalık kontrol
    static func tick() {
        guard on, !ud.bool(forKey: "facePending"), let old = ud.string(forKey: "skyAutoFace") else { return }
        guard old != key(Model.shared.d.template) else { return }
        Model.keepLog("Gökyüzü değişti: kadran kendiliğinden yenilenecek")
        ud.set(true, forKey: "facePending")
    }
}
