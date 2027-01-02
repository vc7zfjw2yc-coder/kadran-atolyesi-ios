import SwiftUI
import UIKit

/// Windows'taki saat panosu: pil, adım, nabız, uyku, alarm, ilaç ve saatteki kadranın resmi. PC'nin gösterdiği karekod okununca
/// bağlanır (kadranatolyesi://pc?k=…). Bilgi telefonda şifrelenir; anahtar yalnız karekodda ve bu telefondadır. Yönetici: Ali Kıyak
final class PcSaat {
    static let shared = PcSaat()
    static let ek = "/s", emirEk = "/k"
    /// Uygulama öndeyken açık kalan bağlantı: PC'den seçilen kadran hemen gelir
    private var live: [Mqtt] = []
    /// Bağlanan hatta bir kez daha gidecek son ayrıntı
    private var detail: Data?, hist: Data?
    private let ud = UserDefaults.standard
    private var lines: [Mqtt] = [], key: PanoAnahtar?, wait: DispatchWorkItem?, back: UIBackgroundTaskIdentifier = .invalid
    private var sent: String { get { ud.string(forKey: "pcSaatSon") ?? "" } set { ud.set(newValue, forKey: "pcSaatSon") } }
    private var sentAt: Date { get { ud.object(forKey: "pcSaatAn") as? Date ?? .distantPast } set { ud.set(newValue, forKey: "pcSaatAn") } }
    private static var faceURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("pc-kadran.jpg") }
    var linked: Bool { key != nil }

    private init() { key = ud.string(forKey: "pcSaatAnahtar").flatMap { PanoAnahtar(metin: $0) } }
    func start() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.front(); self?.changed() }
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.live.forEach { $0.kapat() }; self?.live = [] }
    }
    private func listen(_ m: Mqtt, _ k: PanoAnahtar) {
        m.geldi = { [weak self, weak m] topic, d in
            guard self?.key?.konu == k.konu else { return }
            if topic.hasSuffix(PcEkran.girisEk) {
                if let m = m, let v = k.ac(d, PcEkran.girisEk) { PcEkran.shared.got(v, m, k) }
                return
            }
            if topic.hasSuffix(PcIs.isEk) {
                if let v = k.ac(d, PcIs.isEk), let o = (try? JSONSerialization.jsonObject(with: v)) as? [String: Any] { PcIs.shared.got(o) }
                return
            }
            guard let v = k.ac(d, PcSaat.emirEk), let o = (try? JSONSerialization.jsonObject(with: v)) as? [String: Any] else { return }
            self?.order(o)
        }
    }
    private func front() {
        guard let k = key, live.isEmpty else { return }
        for u in Mqtt.sunucular {
            let m = Mqtt(dinle: [k.konu + PcSaat.emirEk, k.konu + PcIs.isEk, k.konu + PcEkran.girisEk], adresler: [u])
            listen(m, k)
            m.baglandi = { [weak self, weak m] in if let d = self?.detail { m?.yayinla(k.konu + PcIs.ek, d, sakla: true) }; if let h = self?.hist { m?.yayinla(k.konu + PcIs.gecmisEk, h, sakla: true) } }
            m.ac()
            live.append(m)
        }
    }

    // MARK: PC'den seçilen kadran

    private var orderAt: Double { get { ud.double(forKey: "pcEmirAn") } set { ud.set(newValue, forKey: "pcEmirAn") } }
    private var orderName: String { get { ud.string(forKey: "pcEmirAd") ?? "" } set { ud.set(newValue, forKey: "pcEmirAd") } }
    /// gidiyor, tamam, olmadı
    private var orderState: String { get { ud.string(forKey: "pcEmirHal") ?? "" } set { ud.set(newValue, forKey: "pcEmirHal") } }
    /// Gelen emir geçerli mi: yeni ve en çok 12 saatlik. Saklanan eski emir yeniden gelirse atlanır
    static func fresh(_ t: Double, last: Double, now: Date) -> Bool { t > last && abs(now.timeIntervalSince1970 * 1000 - t) < 12 * 3_600_000 }
    private func order(_ o: [String: Any]) {
        guard let t = (o["t"] as? NSNumber)?.doubleValue, let n = o["n"] as? String, PcSaat.fresh(t, last: orderAt, now: Date()) else { return }
        orderAt = t; orderName = n
        let m = Model.shared
        guard let f = Gallery.all.first(where: { $0.name == n && !FaceNumber.hidden($0.template) }) else { finish("Bu kadran telefondaki uygulamada yok. Kadran Atölyesi'ni güncelle."); return }
        guard m.deviceId != nil else { finish("Telefonda önce saati seç."); return }
        orderState = "gidiyor"
        m.d.template = f.template
        m.status = "PC'den seçildi: \(n)"
        push(force: true)
        send(0)
    }
    /// Saat o an meşgulse sırasını bekler; 2 dakikada boşalmazsa dakikalık kontrol gönderir
    private func send(_ i: Int) {
        let m = Model.shared, t = orderAt
        if m.busy || m.up.busy {
            if i < 24 { DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in if self?.orderAt == t { self?.send(i + 1) } } } else { ud.set(true, forKey: "facePending") }
            return
        }
        m.send()
        if !m.busy { ud.set(true, forKey: "facePending"); finish(m.status) }
    }
    private func finish(_ s: String) { orderState = s; push(force: true) }
    /// Kadran gönderimi bitti
    static func done(_ ok: Bool, _ name: String) {
        let p = shared
        guard p.key != nil, p.orderState == "gidiyor" || (ok && p.orderState != "tamam"), name == p.orderName, !name.isEmpty else { return }
        if !ok { p.ud.set(true, forKey: "facePending") }   // dakikalık kontrol saat yakındayken yeniden dener
        // faceTpl bu çağrıdan sonra yazılır
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { p.finish(ok ? "tamam" : "Saate ulaşılamadı, birkaç dakika sonra yeniden denenecek.") }
    }

    // MARK: bilgi

    /// Kadran saate gidince resmi saklanır; hazır dosya gönderildiyse resim bilinmez
    static func face(_ img: UIImage?) {
        if let d = img.flatMap({ small($0) }) { try? d.write(to: faceURL, options: .atomic) } else { try? FileManager.default.removeItem(at: faceURL) }
        shared.changed()
    }
    static func small(_ img: UIImage) -> Data? {
        let s = CGSize(width: 205, height: 251), f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: s, format: f).image { c in UIColor.black.setFill(); c.fill(CGRect(origin: .zero, size: s)); img.draw(in: CGRect(origin: .zero, size: s)) }.jpegData(compressionQuality: 0.72)
    }
    private static func ms(_ d: Date) -> Int64 { Int64(d.timeIntervalSince1970 * 1000) }

    /// İlaçların sıradaki vakitleri: her gün olanlar ve birkaç günde bir olanlar
    static func medicine(_ daily: [Int], _ plan: [[Double]], _ now: Date) -> [Date] {
        let c = Calendar.current
        var out: [Date] = []
        for m in daily { for k in 0..<3 { if let day = c.date(byAdding: .day, value: k, to: now), let t = c.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day), t > now { out.append(t) } } }
        for p in plan where p.count == 2 && p[1] >= 1 {
            var d = Date(timeIntervalSince1970: p[0] / 1000), n = 0
            while d <= now, n < 4000, let x = c.date(byAdding: .day, value: Int(p[1]), to: d) { d = x; n += 1 }
            for _ in 0..<2 where d > now { out.append(d); d = c.date(byAdding: .day, value: Int(p[1]), to: d) ?? .distantPast }
        }
        return Array(Array(Set(out)).sorted().prefix(3))
    }
    /// PC'ye giden her şey; gün değişince PC adım ve uykuyu kendisi siler
    static func info(_ now: Date = Date()) -> [String: Any] {
        let c = Calendar.current, a = BatteryLog.all(), ud = UserDefaults.standard
        var o: [String: Any] = ["gun": ms(c.startOfDay(for: now))]
        if let l = a.last { o["pil"] = l.v; o["pilAn"] = ms(l.t); o["sarj"] = BatteryLog.charging(a) }
        if let e = BatteryForecast.end(a), e > now { o["biter"] = Int64(e.timeIntervalSince1970 / 1800) * 1_800_000 }
        let st = HealthLog.steps.filter { c.isDate($0.t, inSameDayAs: now) }
        o["adim"] = st.reduce(0) { $0 + $1.steps }
        if let h = HealthLog.heart.last, now.timeIntervalSince(h.t) < 12 * 3600 { o["nabiz"] = h.bpm }
        let sl = HealthLog.night(endingOn: now).filter { $0.stage != 2 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        if sl > 0 { o["uyku"] = Int(sl / 60) }
        let n = PhoneAlarm.names
        o["alarm"] = (PhoneAlarm.list ?? []).prefix(8).map { ["m": $0, "n": n[$0] ?? ""] as [String: Any] }
        if StripAlert.enabled.contains(.ilac) { o["ilac"] = medicine(StripAlert.medicine, StripAlert.plan, now).map { ms($0) } }
        if let t = ud.object(forKey: "faceTpl") as? Int, let k = Gallery.name(t) { o["kadran"] = k }
        if let d = try? Data(contentsOf: faceURL) { o["resim"] = d.base64EncodedString() }
        let p = PcSaat.shared
        if p.orderAt > 0 { o["emir"] = ["t": Int64(p.orderAt), "h": p.orderState] as [String: Any] }
        o["fav"] = (ud.array(forKey: "favs") as? [Int] ?? []).filter { !FaceNumber.hidden($0) }.compactMap { FaceNumber.of($0) }
        o["gizli"] = Set(FaceHide.list).union(FaceHide.gone).sorted().compactMap { FaceNumber.of($0) }
        return o
    }

    // MARK: gönderme

    /// Saatten bilgi geldi ya da uygulama açıldı. Açıkken hemen, arka planda en sık 10 dakikada bir gider
    func changed() {
        guard key != nil else { return }
        wait?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.push(force: false) }
        wait = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: w)
    }
    private func push(force: Bool) {
        guard let k = key else { return }
        let m = Model.shared
        // ilk bağlanışta kadran resmi henüz yoksa ekrandaki kadran saattekiyle aynıysa o kullanılır
        if !FileManager.default.fileExists(atPath: PcSaat.faceURL.path), ud.object(forKey: "faceTpl") as? Int == m.d.template, !ud.bool(forKey: "facePending"), let d = m.preview.flatMap({ PcSaat.small($0) }) { try? d.write(to: PcSaat.faceURL, options: .atomic) }
        var o = PcSaat.info()
        var short = o; short["pilAn"] = nil
        guard let s = try? JSONSerialization.data(withJSONObject: short, options: .sortedKeys) else { return }
        let sum = PanoAnahtar(Data(s)).konu   // yalnız özet: değişti mi diye bakılır
        let old = Date().timeIntervalSince(sentAt)
        // geçmiş arka planda da yenilenir: PC'de nabız ve uyku için uygulamayı açmak gerekmez
        pushHistory()
        if UIApplication.shared.applicationState == .active { pushDetail() }
        guard force || (sum != sent && (old > 600 || UIApplication.shared.applicationState == .active)) || old > 3600 else { return }
        o["t"] = PcSaat.ms(Date())
        guard let d = try? JSONSerialization.data(withJSONObject: o), let c = k.kapat(d, PcSaat.ek) else { return }
        publish(k, c) { [weak self] in self?.sent = sum; self?.sentAt = Date() }
    }
    /// Saatim ve Kadran ayarları sayfalarının ayrıntısı; değişmediyse gitmez
    private func pushHistory() {
        guard let k = key, let z = PcIs.shared.packHistory(), let c = k.kapat(z, PcIs.gecmisEk) else { return }
        hist = c
        for m in live + lines where m.bagli { m.yayinla(k.konu + PcIs.gecmisEk, c, sakla: true) }
    }
    func pushDetail() {
        guard let k = key, let o = PcIs.shared.pack(force: false), let d = try? JSONSerialization.data(withJSONObject: o), let c = k.kapat(d, PcIs.ek) else { return }
        detail = c
        if live.contains(where: { $0.bagli }) || lines.contains(where: { $0.bagli }) { for m in live + lines where m.bagli { m.yayinla(k.konu + PcIs.ek, c, sakla: true) } }
        else if live.isEmpty, lines.isEmpty { publish(k, c, ek: PcIs.ek) }
    }
    /// Kısa bağlantı: bırakır ve kapanır; sunucu son bilgiyi şifreli saklar, PC sonra açılsa da alır
    private func publish(_ k: PanoAnahtar, _ d: Data, ek: String = PcSaat.ek, _ done: @escaping () -> Void = {}) {
        for m in live where m.bagli { m.yayinla(k.konu + ek, d, sakla: true); if d.isEmpty { m.yayinla(k.konu + PcIs.ek, Data(), sakla: true); m.yayinla(k.konu + PcIs.gecmisEk, Data(), sakla: true) } }
        if live.contains(where: { $0.bagli }), live.allSatisfy({ $0.bagli }) { done(); return }
        lines.forEach { $0.kapat() }
        var new: [Mqtt] = []
        for u in Mqtt.sunucular {
            let m = Mqtt(dinle: [k.konu + PcSaat.emirEk, k.konu + PcIs.isEk], adresler: [u])
            listen(m, k)
            m.baglandi = { [weak self, weak m] in
                m?.yayinla(k.konu + ek, d, sakla: true)
                if d.isEmpty { m?.yayinla(k.konu + PcIs.ek, Data(), sakla: true); m?.yayinla(k.konu + PcIs.gecmisEk, Data(), sakla: true) } else if ek != PcIs.ek, let x = self?.detail { m?.yayinla(k.konu + PcIs.ek, x, sakla: true) ; if let h = self?.hist { m?.yayinla(k.konu + PcIs.gecmisEk, h, sakla: true) } }
                done()
            }
            m.ac()
            new.append(m)
        }
        lines = new
        if back == .invalid { back = UIApplication.shared.beginBackgroundTask { [weak self] in self?.release() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 14) { [weak self] in
            new.forEach { $0.kapat() }
            guard let self = self, self.lines.first === new.first else { return }
            self.lines = []
            self.release()
        }
    }
    private func release() {
        guard back != .invalid else { return }
        UIApplication.shared.endBackgroundTask(back)
        back = .invalid
    }

    // MARK: karekod

    /// true: bağlantı PC panosunundu
    func open(_ u: URL) -> Bool {
        guard u.scheme == "kadranatolyesi", u.host?.lowercased() == "pc" else { return false }
        let k = URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "k" }?.value ?? ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.ask(k) }
        return true
    }
    func manage() { if let k = key { ask(k.metin) } }
    private func ask(_ t: String) {
        guard let a = PanoAnahtar(metin: t) else { tell("Karekod okunamadı", "PC'deki karekodu yeniden okut."); return }
        let same = key?.konu == a.konu
        let s = UIAlertController(title: same ? "PC bağlı" : "PC'deki saat panosuna bağlansın mı?",
                                  message: same ? "Bilgiler yeniden gönderilebilir ya da bağlantı kesilebilir." : "Saatin pili, adım, nabız, uyku, alarm, ilaç, sayaç ve notlar ile kadranın resmi PC'ye şifreli gider. PC'den kadran, alarm, sayaç, not ve kadran ayarları değiştirilebilir. Yalnız kendi PC'nin karekodunu onayla.",
                                  preferredStyle: .alert)
        if same { s.addAction(UIAlertAction(title: "Bağlantıyı kes", style: .destructive) { _ in self.cut() }) }
        s.addAction(UIAlertAction(title: "Vazgeç", style: .cancel))
        s.addAction(UIAlertAction(title: same ? "Yeniden gönder" : "Bağla", style: .default) { _ in self.link(a) })
        show(s)
    }
    private func link(_ a: PanoAnahtar) {
        let old = key.flatMap { $0.konu != a.konu ? $0 : nil }
        if let o = old { publish(o, Data()) }   // eski PC'nin sunucuda kalan bilgisi silinir
        key = a
        ud.set(a.metin, forKey: "pcSaatAnahtar")
        sent = ""; sentAt = .distantPast
        detail = nil; hist = nil; PcIs.shared.reset()
        live.forEach { $0.kapat() }; live = []
        front()
        DispatchQueue.main.asyncAfter(deadline: .now() + (old != nil ? 6 : 0.2)) { self.push(force: true) }
        Model.shared.objectWillChange.send()
        tell("PC bağlandı", "Bilgiler birkaç saniye içinde PC'de görünür. Telefon saatten bilgi aldıkça yenilenir.")
    }
    private func cut() {
        if let k = key { publish(k, Data()) }
        live.forEach { $0.kapat() }; live = []
        key = nil
        ud.removeObject(forKey: "pcSaatAnahtar")
        Model.shared.objectWillChange.send()
        tell("Bağlantı kesildi", "PC'ye artık bilgi gitmez.")
    }
    private func tell(_ b: String, _ m: String) {
        let s = UIAlertController(title: b, message: m, preferredStyle: .alert)
        s.addAction(UIAlertAction(title: "Tamam", style: .default))
        show(s)
    }
    private func show(_ s: UIAlertController) {
        let w = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first
        var v = w?.rootViewController
        while let p = v?.presentedViewController, !p.isBeingDismissed { v = p }
        v?.present(s, animated: true)
    }
}

extension FaceCheck {
    static func pcSaat(_ lines: inout [String]) {
        let c = Calendar.current, n = c.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 23, minute: 40))!
        let first = c.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 9))!
        let f = DateFormatter(); f.dateFormat = "d.M HH:mm"
        let a = PanoAnahtar(Data((0..<32).map { UInt8($0) }))
        let box = a.kapat(Data("deneme".utf8), PcSaat.ek)
        var o = PcSaat.info(n); let r = (o["resim"] as? String)?.count ?? 0; o["resim"] = nil
        lines.append("PCSAAT|konu \(a.konu == "arck/b98c634954d5bc803731a08527501f2a")|şifre \(box.flatMap { a.ac($0, PcSaat.ek) } == Data("deneme".utf8))|başka ek \(box.flatMap { a.ac($0, "/w") } == nil)|ilaç \(PcSaat.medicine([600], [[first.timeIntervalSince1970 * 1000, 2]], n).map { f.string(from: $0) })|resim \(r)|emir \(PcSaat.fresh(1000, last: 0, now: Date(timeIntervalSince1970: 1)))\(!PcSaat.fresh(1000, last: 1000, now: Date(timeIntervalSince1970: 1)))\(!PcSaat.fresh(1000, last: 0, now: Date(timeIntervalSince1970: 90000)))|json \(JSONSerialization.isValidJSONObject(o))|\(o.keys.sorted())")
    }

    /// PC'deki kadran listesi: her kadranın küçük resmi ve yeri (pc-kadran dalı)
    static func pcList(_ dir: URL) {
        let out = dir.appendingPathComponent("pc")
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        var l: [[String: Any]] = []
        for t in GalleryGroup.byDate {
            guard let no = FaceNumber.of(t.template) else { continue }
            autoreleasepool {
                var d = Design(); d.template = t.template
                let p = GalleryGroup.place(t)
                if let j = PcSaat.small(UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage)) { try? j.write(to: out.appendingPathComponent("\(no).jpg")) }
                l.append(["n": t.name, "no": no, "g": p.group.rawValue, "s": p.sub])
            }
        }
        let j: [String: Any] = ["bolum": GalleryGroup.filters.map { ["ad": $0.rawValue, "alt": $0.subs] as [String: Any] }, "kadran": l]
        try? JSONSerialization.data(withJSONObject: j, options: .sortedKeys).write(to: out.appendingPathComponent("liste.json"))
    }
}
