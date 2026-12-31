import UIKit
import UserNotifications

/// Uyarı kadranın içinde gizli bekler: semt adını seçen sayının (tür 21) boş duran 8 ve 9 değerleri uyarı resmini gösterir.
/// Küçük hava paketiyle gelir ve gider, "Yükseltiliyor" ekranı çıkmaz. Saat tam ekran canlı resmi açamadığı için
/// resim dört parçadır (Gökyüzü hava 4'te denenen ölçü). Yönetici: Ali Kıyak
extension FaceAlert {
    private static var ud: UserDefaults { .standard }
    static let tag = "sabit_uyari"
    /// Uyarının içine konduğu kadranlar. Boş: saatte denendi (24.12.2026), Hava ekranı'nda saat kendi hazır kadranına düştü;
    /// uyarı her kadranda yükleme ile gelir (FaceAlert.begin).
    static let hosts: Set<String> = []

    /// Saatteki kadran uyarıyı içinde taşıyor mu: yüklemesiz sayacın örtüsü (29.12.2026) ya da eski tam ekran yol
    static var carries: Bool { HideTimer.ready && LiveText.onFace.slots.contains("pil") || !hosts.isEmpty && LiveText.onFace.alert }
    /// Uyarı yüklemesiz yolla mı gösteriliyor
    static var live: Bool { ud.bool(forKey: "faLiveMode") }
    /// Saate gitmesi gereken değer: 0 yok, 8 akşama yetmez, 9 sabaha yetmez
    static var liveValue: Int { ud.integer(forKey: "faLive") }
    /// Uyarıda yazan pil yüzdesi
    static var level: Int { max(1, min(99, BatteryLog.all().last?.v ?? Model.shared.battery ?? 20)) }
    /// Uyarı kadranı yüklü: saate başka bir şey yüklenmesin (yüklemesiz uyarıda hava ve kadran gidebilir)
    static var blocking: Bool { active && !live || Coach.active }

    // MARK: Kadrana yerleştirme

    /// Kadranın son hâline gizli uyarıyı ekler. Saatin 15 öğe sınırına sığmazsa hiçbir şey değişmez.
    static func embed(_ L: inout Renderer.Layout, _ s: Design) {
        guard on, BatteryForecast.nightOn || BatteryForecast.dayOn, hosts.contains(Gallery.name(s.template) ?? ""),
              let hour = L.items.first(where: { $0.kind == 6 && $0.type == DataType.hour }) else { return }
        // hep aynı kalan küçük resimler (iki nokta, °, hava yazısı) zemine çizilir: öğe sayısından düşer
        let colon = L.items.first { $0.kind == 4 && $0.x == hour.x + 2 * hour.dw && $0.y == hour.y }
        let flat = L.items.filter { $0.kind == 4 && ($0 === colon || $0.tag == "sabit_hava" || $0.tag == "havakisa") }
        // saat, pil, cevapsız ve bağlantı uyarının üstünde kalır
        func isTop(_ it: Renderer.Item) -> Bool {
            it.type == DataType.hour && it.kind == 6 || it.type == DataType.minute && it.kind == 6 || it.type == DataType.battery && it.kind == 6
                || it.type == Templates.gaugeBattery && it.kind == 5 || it.type == Renderer.typeLink && it.kind == 5 || it.tag == "cevapsiz"
        }
        let rest = L.items.filter { it in !flat.contains { $0 === it } && !isTop(it) }
        let top = L.items.filter { it in !flat.contains { $0 === it } && isTop(it) }
        var N = Renderer.Layout(bg: L.bg)
        N.items = rest + tiles(colon) + top
        let baked = Renderer.bakeSet(N)
        guard N.items.filter({ $0.kind != 8 && !baked.contains(ObjectIdentifier($0)) }).count <= 15 else { return }
        for it in flat { L.bg.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        L.items = N.items
    }

    private static func tiles(_ colon: Renderer.Item?) -> [Renderer.Item] {
        let tw = Renderer.W / 2, th = Renderer.H / 2
        let night = picture(.night, colon), day = picture(.day, colon)
        return [(0, 0), (tw, 0), (0, th), (tw, th)].map { (x: Int, y: Int) -> Renderer.Item in
            let r = CGRect(x: x, y: y, width: tw, height: th)
            // her parçanın boş resmi dosyada da ayrı olsun (Gökyüzü hava 4'teki gibi hiçbir parça ortak resim kullanmasın):
            // gözle görülmeyen tek nokta, yeri parçaya göre değişir
            let empty = Bitmap(tw, th)
            empty.ctx.setFillColor(UIColor(white: 0, alpha: 0.03).cgColor)
            empty.ctx.fillBox(CGRect(x: 40 + (x > 0 ? 8 : 0) + (y > 0 ? 16 : 0), y: 100, width: 1, height: 1))
            let imgs = [Bitmap](repeating: empty, count: 8) + [Gallery.crop(day, r), Gallery.crop(night, r)]
            let it = Renderer.Item(6, imgs, x, y, type: LiveText.typeCity, align: Align.left, dw: tw, dh: th, sample: 0)
            it.tag = tag
            return it
        }
    }

    /// Uyarı resmi: üst satır (saat, bağlantı, pil) kadranın canlı öğeleriyle dolar
    static func picture(_ k: BatteryForecast.Kind, _ colon: Renderer.Item?) -> Bitmap {
        let b = Gallery.black(), c = b.ctx, mid = CGFloat(Renderer.W) / 2
        Gallery.hwBatteryFrame(c)
        if let i = colon { b.draw(i.imgs[0], CGFloat(i.x), CGFloat(i.y)) }
        c.setFillColor(UIColor(red: 0.48, green: 0.36, blue: 1, alpha: 1).cgColor)
        c.fillPart(UIBezierPath(roundedRect: CGRect(x: mid - 60, y: 112, width: 120, height: 120), cornerRadius: 31))
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(7.5)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: mid - 26, y: 142, width: 52, height: 60), cornerRadius: 16))
        c.setLineWidth(7); c.setLineCap(.round); c.setLineJoin(.round)
        c.move(to: CGPoint(x: mid, y: 157)); c.addLine(to: CGPoint(x: mid, y: 173)); c.addLine(to: CGPoint(x: mid + 10, y: 179)); c.strokePath()
        let st = style, big: CGFloat = st == 2 ? 1.28 : 1
        func line(_ t: String, _ size: CGFloat, title: Bool, _ col: UIColor, _ cy: CGFloat) {
            var z = size
            while z > 18, Renderer.advance(font(st, z, title: title), t) > 360 { z -= 1 }
            Gallery.hwText(b, t, font(st, z, title: title), mid, cy, col)
        }
        line(k.title, 39 * big, title: true, colors[color], 286)
        line(k.tail, 33 * big, title: false, UIColor(white: 0.88, alpha: 1), 341)
        return b
    }

    // MARK: Gönderme

    /// Son hava paketini uyarı değeriyle yeniden gönderir (birkaç yüz bayt)
    static func push(_ done: @escaping (Bool, String) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId, let last = ud.data(forKey: "lastWx") else { done(false, "Önce kadranı bir kez Saate gönder."); return }
        guard !Coach.active else { done(false, "Saatte sayaç var, bitince gösterilir."); return }
        guard !m.busy, !m.up.busy else { done(false, "Saate başka bir şey gönderiliyor, biraz sonra yeniden dene."); return }
        let v = liveValue
        m.busy = true
        m.up.keep(id: id)
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](last), at: ud.object(forKey: "xAt") as? Date ?? Date())) { ok, t in
            m.busy = false
            if ok { ud.set(v, forKey: "faLiveSent"); StripAlert.mark() }
            Model.keepLog((v == 0 ? "Pil uyarısı kapatma" : "Pil uyarısı") + (ok ? ": gitti, yüklemesiz" : " gitmedi: " + t))
            done(ok, t)
        }
    }

    static func beginLive(end: Date, kind: BatteryForecast.Kind, test: Bool, _ done: @escaping (Bool, String) -> Void) {
        ud.set(kind == .night ? 9 : 8, forKey: "faLive")
        push { ok, t in
            guard ok else {
                ud.set(0, forKey: "faLive")
                done(false, "Uyarı gitmedi: " + t)
                return
            }
            ud.set(true, forKey: "faLiveMode")
            let sec = started(kind: kind, test: test)
            notifyAll(kind: kind, end: end, test: test)
            for k in [1.0, 12, 40, 110] {
                DispatchQueue.main.asyncAfter(deadline: .now() + sec + k) { liveTick() }
            }
            done(true, "Uyarı saatte. " + (test ? "1 dakika sonra kendiliğinden kalkar." : ""))
        }
    }

    /// Süre dolduysa ya da saat şarja takıldıysa uyarıyı kaldırır; gitmeyen kapatma yeniden denenir
    static func liveTick() {
        if live, active, expired { stopLive() }
        // yüklemesiz sayacın örtüsündeyse öbür uyarılarla birlikte yollanır
        if LiveText.onFace.timer { StripAlert.tick(); return }
        guard LiveText.onFace.alert, ud.integer(forKey: "faLiveSent") != liveValue else { return }
        push { _, _ in }
    }
    static func stopLive() {
        ud.set(0, forKey: "faLive")
        ud.set(false, forKey: "faActive")
        ud.set(false, forKey: "faLiveMode")
        clearNotices()
    }

    /// Telefondaki "Saatteki uyarıyı kapat" ve ayar sayfasındaki düğme
    static func dismiss() {
        guard active else { return }
        if live {
            stopLive()
            for k in [0.0, 6, 20, 60] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { liveTick() } }
        } else {
            clearNotices()
            ud.set(Date(), forKey: "faUntil")
            ud.set(true, forKey: "faTest")
            for k in [0.1, 40, 110] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { if active || restoring { Model.shared.autoSync() } } }
        }
    }

    // MARK: Bildirim

    static func clearNotices() {
        let c = UNUserNotificationCenter.current(), ids = BatteryForecast.Kind.allCases.map { $0.id }
        c.removePendingNotificationRequests(withIdentifiers: ids)
    }
    /// Telefon bildirimi (saate de düşer), basılı tutunca kapatma düğmesi çıkar
    static func notice(_ k: BatteryForecast.Kind, _ end: Date, after: TimeInterval) {
        let n = UNMutableNotificationContent()
        n.title = k.title; n.body = k.body(end); n.sound = .default
        n.categoryIdentifier = AlertActions.category
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: k.id, content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, after), repeats: false)))
    }
    /// Yüklemesiz uyarı: hemen haber ver, 3. dakikada bir kez daha titret
    private static func notifyAll(kind: BatteryForecast.Kind, end: Date, test: Bool) {
        let m = Model.shared
        clearNotices()
        if UIApplication.shared.applicationState == .active {   // uygulama açıkken telefon bildirimi görünmez: doğrudan saate
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { m.sendNotice(kind.title, kind.body(end), quiet: true) }
        } else { notice(kind, end, after: 1) }
        if !test {
            DispatchQueue.main.asyncAfter(deadline: .now() + 180) {
                if active, live, !expired { m.sendNotice(kind.title, kind.body(end), quiet: true) }
            }
        }
    }
}

/// Bildirimdeki düğme
final class AlertActions: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AlertActions()
    static let category = "pil-uyari", close = "pil-uyari-kapat", pill = "ilac-uyari", took = "ilac-aldim"
    /// Uygulama açıkken de görünecekler
    private static let shown = ["sayac-", "ilac-", "takvim-", "serit-yagmur", "telefonu-bul", "deprem", "dinlenme", "pil-az", "arac-", "yer-", "hafta"]

    static func setUp() {
        let c = UNUserNotificationCenter.current()
        c.delegate = shared
        let a = UNNotificationAction(identifier: close, title: "Saatteki uyarıyı kapat", options: [])
        c.setNotificationCategories([UNNotificationCategory(identifier: category, actions: [a], intentIdentifiers: [], options: []),
                                  UNNotificationCategory(identifier: pill, actions: [UNNotificationAction(identifier: took, title: "İlacı aldım", options: [])], intentIdentifiers: [], options: [])])
    }

    /// Uygulama ekranda açıkken de sayaç ve Telefonu bul bildirimi görünsün, çalsın (öbürleri eskisi gibi)
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let id = notification.request.identifier
        completionHandler(AlertActions.shown.contains { id.hasPrefix($0) } ? [.banner, .list, .sound] : [])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let pill = response.actionIdentifier == AlertActions.took, hit = response.actionIdentifier == AlertActions.close || pill
        DispatchQueue.main.async {
            if pill { StripAlert.taken() } else if hit { FaceAlert.dismiss() }
            // kapatma paketi gitsin diye kısa bir süre tanı
            DispatchQueue.main.asyncAfter(deadline: .now() + (hit ? 8 : 0)) { completionHandler() }
        }
    }
}
