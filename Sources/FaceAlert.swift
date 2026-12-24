import SwiftUI
import UserNotifications

/// "Pil sabaha yetmez" uyarısı ekranı kaplasın: saate kısa süreliğine sade bir uyarı kadranı yüklenir, saat titrer,
/// süre dolunca (ya da şarja takılınca) seçili kadran kendiliğinden geri gelir. Design: Ali Kıyak
enum FaceAlert {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.object(forKey: "sBatFull") as? Bool ?? true }
    /// Dakika; 0: şarja takana kadar (en geç sabah)
    static var minutes: Int { ud.object(forKey: "sBatFullMin") as? Int ?? 5 }
    /// Yedek bildirim: uyarı kadranı bu kadar dakikada gidemediyse yalnız bildirim gelir
    static let fallback = 4

    /// Uyarı kadranı şu an saatte
    static var active: Bool { ud.bool(forKey: "faActive") }
    /// Uyarı bitti, seçili kadran geri yüklenmeli (gidene kadar durur, uygulama kapansa da unutulmaz)
    static var restoring: Bool { ud.bool(forKey: "faRestore") }
    static var justReleased: Bool { Date().timeIntervalSince(ud.object(forKey: "faReleased") as? Date ?? .distantPast) < 180 }

    // MARK: Kadran

    static func layout(_ end: String, level: Int) -> Renderer.Layout {
        let bg = Gallery.black(), c = bg.ctx, mid = CGFloat(Renderer.W) / 2
        // mor simge
        c.setFillColor(UIColor(red: 0.48, green: 0.36, blue: 1, alpha: 1).cgColor)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: mid - 48, y: 112, width: 96, height: 96), cornerRadius: 25).cgPath); c.fillPath()
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(6)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: mid - 21, y: 136, width: 42, height: 48), cornerRadius: 13).cgPath); c.strokePath()
        c.setLineWidth(5.5); c.setLineCap(.round); c.setLineJoin(.round)
        c.move(to: CGPoint(x: mid, y: 148)); c.addLine(to: CGPoint(x: mid, y: 161)); c.addLine(to: CGPoint(x: mid + 8, y: 166)); c.strokePath()
        // yazılar kenara taşmasın
        func line(_ t: String, _ size: CGFloat, _ w: UIFont.Weight, _ col: UIColor, _ cy: CGFloat) {
            var z = size
            while z > 18, Renderer.advance(Gallery.hwSys(z, w), t) > 350 { z -= 1 }
            Gallery.hwText(bg, t, Gallery.hwSys(z, w), mid, cy, col)
        }
        let soft = UIColor(white: 0.88, alpha: 1), gray = UIColor(white: 0.75, alpha: 1)
        line("Pil sabaha yetmez", 37, .bold, .white, 254)
        line("Pil \(end) gibi biter.", 31, .medium, soft, 314)
        line("Yatmadan şarj et.", 31, .medium, soft, 355)
        // pil çerçevesi ve "%"
        let red = UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1)
        c.setStrokeColor(UIColor(white: 0.6, alpha: 1).cgColor); c.setLineWidth(3)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 136, y: 410, width: 58, height: 29), cornerRadius: 8).cgPath); c.strokePath()
        c.setFillColor(UIColor(white: 0.6, alpha: 1).cgColor); c.fill(CGRect(x: 198, y: 419, width: 4, height: 11))
        let pct = Renderer.textImage(Gallery.hwSys(32, .semibold), "%", red)
        bg.draw(pct, 212, CGFloat(424 - pct.h / 2))

        var L = Renderer.Layout(bg: bg)
        // saat: canlı rakamlar, ortada sabit iki nokta
        let cd = Renderer.digitSet(Gallery.hwSys(40, .medium), gray, gray), now = Templates.now(), cy = 64
        Gallery.hwText(bg, ":", Gallery.hwSys(40, .medium), mid, CGFloat(cy) - 3, gray)
        L.items.append(Renderer.Item(6, cd.imgs, Int(mid) - 6 - 2 * cd.w, cy - cd.h / 2, type: DataType.hour, dw: cd.w, dh: cd.h, sample: now.h, pad2: true))
        L.items.append(Renderer.Item(6, cd.imgs, Int(mid) + 6, cy - cd.h / 2, type: DataType.minute, dw: cd.w, dh: cd.h, sample: now.m, pad2: true))
        let fills = (0...10).map { (f: Int) -> Bitmap in
            let b = Bitmap(48, 19)
            b.ctx.setFillColor((f <= 2 ? UIColor(red: 1, green: 0.27, blue: 0.23, alpha: 1) : UIColor(red: 0.3, green: 0.8, blue: 0.38, alpha: 1)).cgColor)
            b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(6, 48 * CGFloat(f) / 10), height: 19), cornerRadius: 4).cgPath)
            b.ctx.fillPath()
            return b
        }
        L.items.append(Renderer.Item(5, fills, 141, 415, type: Templates.gaugeBattery, sample: (level + 5) / 10))
        let nd = Renderer.digitSet(Gallery.hwSys(32, .semibold), red, red)
        L.items.append(Renderer.Item(6, nd.imgs, 212 + pct.w, 424 - nd.h / 2, type: DataType.battery, align: Align.left, dw: nd.w, dh: nd.h, sample: level))
        return L
    }

    // MARK: Gönder ve geri al

    /// Uyarı kadranını yükler; ekrana gelince saati titreten mesajı gönderir
    static func begin(end: Date, test: Bool, _ done: @escaping (Bool, String) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId else { done(false, "Önce saati seç."); return }
        guard !m.busy, !m.up.busy else { done(false, "Saate başka bir şey gönderiliyor, biraz sonra yeniden dene."); return }
        let level = BatteryLog.all().last?.v ?? m.battery ?? 20
        guard level > 5 else { done(false, "Pil çok az, kadran yüklenmedi."); return }
        let at = BatteryForecast.clock(end)
        m.busy = true; m.progress = 0
        m.up.keep(id: id)
        DispatchQueue.global(qos: .userInitiated).async {
            let data = Renderer.build(layout(at, level: level), Design(), kind: 1)
            DispatchQueue.main.async {
                m.up.upload(id: id, file: data, faceId: FaceBuilder.crc16(data)) { ok, t in
                    m.busy = false
                    Model.keepLog(ok ? "Pil uyarısı kadranı gönderildi [\(data.count / 1024) KB]" : "Pil uyarısı kadranı gitmedi: " + t)
                    guard ok else {
                        // yarıda kaldıysa saat kendi kadranına düşer: seçili kadran yeniden yüklensin
                        if m.progress > 0 { ud.set(true, forKey: "faceBroken") }
                        done(false, "Uyarı kadranı gitmedi: " + t)
                        return
                    }
                    let sec = test ? 60 : minutes > 0 ? Double(minutes) * 60 : max(3600, BatteryForecast.morning().timeIntervalSinceNow)
                    ud.set(Date().addingTimeInterval(sec), forKey: "faUntil")
                    ud.set(test, forKey: "faTest")
                    ud.set(false, forKey: "faRestore")
                    ud.set(true, forKey: "faActive")
                    let title = "Pil sabaha yetmez", body = "Pil \(at) gibi biter. Yatmadan şarj et."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { m.sendNotice(title, body, quiet: true) }
                    if !test {
                        // 3. dakikada bir kez daha: telefona bildirim (saate de düşer); uygulama açıksa doğrudan saate
                        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["pil-sabah"])
                        Smart.notify("pil-sabah", title, body, at: Date().addingTimeInterval(180))
                        DispatchQueue.main.asyncAfter(deadline: .now() + 180) {
                            if active, !charging, UIApplication.shared.applicationState == .active { m.sendNotice(title, body, quiet: true) }
                        }
                    }
                    // süre dolunca hemen; olmazsa kısa aralıklarla yeniden (sonrası dakikalık kontrolde)
                    if sec < 3600 {
                        for k in [1.0, 40, 110, 200] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + sec + k) { if active || restoring { m.autoSync() } }
                        }
                    }
                    done(true, "Uyarı saatte. " + (test ? "1 dakika sonra kadranın geri gelir." : ""))
                }
            }
        }
    }

    private static var charging: Bool { BatteryLog.charging(BatteryLog.all()) }

    /// Uyarı kadranı dursun mu? Süre dolduysa ya da saat şarja takıldıysa geri yüklemeyi başlatır ve false döner
    static func holding() -> Bool {
        guard active else { return false }
        let until = ud.object(forKey: "faUntil") as? Date ?? .distantPast
        if Date() < until, ud.bool(forKey: "faTest") || !charging { return true }
        ud.set(false, forKey: "faActive")
        ud.set(true, forKey: "faRestore")
        ud.set(Date(), forKey: "faReleased")
        if !ud.bool(forKey: "faTest"), charging { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["pil-sabah"]) }
        return false
    }
    /// Seçili kadran saate gitti
    static func restored() {
        ud.set(false, forKey: "faActive")
        ud.set(false, forKey: "faRestore")
    }

    /// Dakikalık kontrol: akşam saatinde pil sabaha yetmeyecekse uyarı kadranını gönderir. true: bu dakikayı kullandı
    static func eveTick() -> Bool {
        guard on, BatteryForecast.nightOn, !active, !restoring else { return false }
        let now = Date(), cal = Calendar.current, m = Model.shared
        guard let eve = cal.date(bySettingHour: BatteryForecast.eveMin / 60, minute: BatteryForecast.eveMin % 60, second: 0, of: now),
              now >= eve, now < eve.addingTimeInterval(Double(fallback) * 60 - 30) else { return false }
        let today = BatteryForecast.dayKey(now)
        guard ud.string(forKey: "sBatNightSet") == today, ud.string(forKey: "faDay") != today,
              !ud.bool(forKey: "faceBroken"), m.deviceId != nil, !m.busy, !m.up.busy else { return false }
        let a = BatteryLog.all()
        guard let e = BatteryForecast.shortfall(a), (a.last?.v ?? 0) > 5 else { return false }
        m.up.rssi { v in
            guard Model.strong(v), !m.busy, !m.up.busy, !active else { return }
            begin(end: e, test: false) { ok, _ in if ok { ud.set(today, forKey: "faDay") } }
        }
        return true
    }
}

/// Akıllı özellikler: ekranı kaplayan uyarının ayarları
struct FaceAlertRows: View {
    let acc: Color
    @AppStorage("sBatFull") private var full = true
    @AppStorage("sBatFullMin") private var minutes = 5
    @State private var msg = ""
    @State private var working = false
    init(acc: Color) { self.acc = acc }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Uyarı ekranı kaplasın", isOn: $full).tint(acc)
            if full {
                HStack {
                    Text("Ekranda kalsın")
                    Spacer()
                    Picker("Ekranda kalsın", selection: $minutes) {
                        Text("5 dk").tag(5); Text("15 dk").tag(15); Text("30 dk").tag(30); Text("Şarja takana kadar").tag(0)
                    }.labelsHidden().tint(acc)
                }
                Button(working ? "Gönderiliyor…" : "Dene: uyarıyı saatte 1 dakika göster") {
                    working = true; msg = "Uyarı kadranı gönderiliyor, saat ve telefon yakın dursun."
                    FaceAlert.begin(end: BatteryForecast.end(BatteryLog.all()) ?? Date().addingTimeInterval(3 * 3600), test: true) { _, t in
                        working = false; msg = t
                    }
                }
                .buttonStyle(Pill(fill: acc)).disabled(working)
                if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
                Text("Saate kısa süreliğine uyarı kadranı yüklenir ve saat titrer, 3. dakikada bir kez daha haber verir. Süre dolunca ya da saat şarja takılınca kadranın kendiliğinden geri gelir. Telefon saate yakın, \"Hava durumunu arka planda canlı tut\" açık olmalı; yoksa yalnız bildirim gelir.").font(.footnote).foregroundColor(.gray)
            }
        }
        .onChange(of: full) { _ in BatteryForecast.check() }
    }
}
