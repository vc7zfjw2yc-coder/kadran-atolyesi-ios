import SwiftUI
import UserNotifications
import UniformTypeIdentifiers

// MARK: - Döviz ve altın (kadranda). Design: Ali Kıyak

enum FX {
    static var stale: Bool {
        let at = UserDefaults.standard.object(forKey: "fxAt") as? Date ?? .distantPast
        return Date().timeIntervalSince(at) > 30 * 60
    }

    static func num(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let s = v as? String {
            // "43,1234" ya da "5.890,12" biçimleri
            let t = s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
            return Double(t) ?? Double(s)
        }
        return nil
    }

    static func fmt(_ v: Double, _ dec: Int) -> String {
        let f = NumberFormatter(); f.locale = Locale(identifier: "tr_TR"); f.numberStyle = .decimal
        f.minimumFractionDigits = dec; f.maximumFractionDigits = dec
        return f.string(from: NSNumber(value: v)) ?? "\(v)"
    }

    /// Önce Truncgil (döviz + gram altın), olmazsa open.er-api (yalnız döviz)
    static func fetch(_ done: @escaping () -> Void) {
        UserDefaults.standard.set(Date(), forKey: "fxAt")
        let u = URL(string: "https://finans.truncgil.com/today.json")!
        URLSession.shared.dataTask(with: u) { data, _, _ in
            var usd: Double?, eur: Double?, gold: Double?
            if let data = data, let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                func sell(_ k: String) -> Double? { (j[k] as? [String: Any]).flatMap { num($0["Satış"] ?? $0["satis"] ?? $0["Selling"]) } }
                usd = sell("USD"); eur = sell("EUR"); gold = sell("gram-altin")
            }
            func finish() {
                var parts: [String] = []
                if let u = usd { parts.append("$ " + fmt(u, 2)) }
                if let e = eur { parts.append("€ " + fmt(e, 2)) }
                if let g = gold { parts.append("Altın " + fmt(g, 0)) }
                if !parts.isEmpty { UserDefaults.standard.set(parts.joined(separator: "  "), forKey: "fxText") }
                DispatchQueue.main.async { done() }
            }
            if usd == nil {
                URLSession.shared.dataTask(with: URL(string: "https://open.er-api.com/v6/latest/TRY")!) { d2, _, _ in
                    if let d2 = d2, let j = try? JSONSerialization.jsonObject(with: d2) as? [String: Any], let r = j["rates"] as? [String: Double] {
                        if let x = r["USD"], x > 0 { usd = 1 / x }
                        if let x = r["EUR"], x > 0 { eur = 1 / x }
                    }
                    finish()
                }.resume()
            } else { finish() }
        }.resume()
    }
}

// MARK: - Ek akıllı özellikler

extension Smart {
    static var chargeMsgOn: Bool { get { ud.object(forKey: "sChargeMsg") as? Bool ?? true } set { ud.set(newValue, forKey: "sChargeMsg") } }
    static var watchLowOn: Bool { get { ud.object(forKey: "sWatchLow") as? Bool ?? true } set { ud.set(newValue, forKey: "sWatchLow") } }
    static var inactOn: Bool { get { ud.bool(forKey: "sInact") } set { ud.set(newValue, forKey: "sInact") } }
    static var waterOn: Bool { get { ud.bool(forKey: "sWater") } set { ud.set(newValue, forKey: "sWater") } }
    static var waterEvery: Int { get { ud.object(forKey: "sWaterEvery") as? Int ?? 90 } set { ud.set(newValue, forKey: "sWaterEvery") } }
    static var sleepSumOn: Bool { get { ud.bool(forKey: "sSleepSum") } set { ud.set(newValue, forKey: "sSleepSum") } }
    static var weeklyOn: Bool { get { ud.bool(forKey: "sWeekly") } set { ud.set(newValue, forKey: "sWeekly") } }

    /// Su hatırlatmaları: 09:00–21:00 arası, seçilen aralıkla, her gün tekrarlayan bildirimler (saate de düşer)
    static func scheduleWater() {
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            c.removePendingNotificationRequests(withIdentifiers: reqs.map { $0.identifier }.filter { $0.hasPrefix("su-") })
            guard waterOn else { return }
            var m = 9 * 60
            var i = 0
            while m <= 21 * 60 && i < 40 {
                let n = UNMutableNotificationContent(); n.title = "Su içme vakti"; n.body = "Bir bardak su iç."; n.sound = .default
                var dc = DateComponents(); dc.hour = m / 60; dc.minute = m % 60
                c.add(UNNotificationRequest(identifier: "su-\(i)", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))
                m += max(30, waterEvery); i += 1
            }
        }
    }

    /// Belirli bir gecenin uyku süresi (o günün sabahı biten gece)
    static func sleepFor(day: Date) -> TimeInterval {
        let cal = Calendar.current
        let d0 = cal.startOfDay(for: day)
        let from = d0.addingTimeInterval(-6 * 3600), to = d0.addingTimeInterval(14 * 3600)
        let r = HealthLog.sleep.filter { $0.t >= from && $0.t <= to }
        var tot: TimeInterval = 0
        for (i, s) in r.enumerated() where [0, 1, 5].contains(s.stage) {   // 2 uyanık, diğerleri uyanma anı
            let e = i + 1 < r.count ? r[i + 1].t : s.t.addingTimeInterval(600)
            tot += e.timeIntervalSince(s.t)
        }
        return tot
    }

    static func hm(_ s: TimeInterval) -> String { let m = Int(s / 60); return "\(m / 60) sa \(m % 60) dk" }

    static func weeklyText() -> String {
        let cal = Calendar.current
        let days = (0..<7).map { cal.date(byAdding: .day, value: -$0, to: cal.startOfDay(for: Date()))! }
        let steps = days.map { d in HealthLog.steps.filter { cal.isDate($0.t, inSameDayAs: d) }.reduce(0) { $0 + $1.steps } }
        let sleeps = days.map { sleepFor(day: $0) }.filter { $0 > 0 }
        let tot = steps.reduce(0, +)
        var t = "Bu hafta \(tot) adım (günde ort. \(tot / 7))."
        if !sleeps.isEmpty { t += " Ortalama uyku \(hm(sleeps.reduce(0, +) / Double(sleeps.count)))." }
        return t
    }
}

extension Model {
    /// Saatin pili düşükse telefona bildirim (bir kez; pil %30'u geçince sıfırlanır)
    func watchBatteryCheck(_ v: Int) {
        let ud = UserDefaults.standard
        if v >= 30 { ud.set(false, forKey: "sWatchLowSent"); ud.set(false, forKey: "sWatchEmptySent") }
        // %10 ve altında ikinci kez haber verir (saatte bildirim açıksa titrer)
        if Smart.watchLowOn, v <= 10, !ud.bool(forKey: "sWatchEmptySent") {
            ud.set(true, forKey: "sWatchEmptySent"); ud.set(true, forKey: "sWatchLowSent")
            Smart.notify("saat-pil", "Saatin pili bitmek üzere", "Kieslect saatin pili %\(v). Şimdi şarja tak.", at: nil)
            return
        }
        guard Smart.watchLowOn, v < 20, !ud.bool(forKey: "sWatchLowSent") else { return }
        ud.set(true, forKey: "sWatchLowSent")
        Smart.notify("saat-pil", "Saatin pili azaldı", "Kieslect saatin pili %\(v). Şarja takmayı unutma.", at: nil)
    }

    /// Pil sağlığı mesajı: yeni bir kullanım tamamlanınca (yani saat tekrar şarja takılınca) saate kısa özet gider.
    func watchHealthCheck() {
        let ud = UserDefaults.standard
        let cyc = BatteryHealth.all()
        guard let last = cyc.last else { return }
        let sent = ud.object(forKey: "healthNoticeAt") as? Date
        if let s = sent, s >= last.s { return }   // bu kullanım için zaten gönderildi
        ud.set(last.s, forKey: "healthNoticeAt")
        guard sent != nil else { return }        // ilk açılışta eski kayıtlar için mesaj atma
        guard let body = BatteryHealth.summary() else { return }
        // şarj mesajlarıyla çakışmasın
        DispatchQueue.main.asyncAfter(deadline: .now() + 25) { [weak self] in
            guard let self = self else { return }
            if self.up.busy { DispatchQueue.main.asyncAfter(deadline: .now() + 15) { self.sendNotice("Saat pili", body, quiet: true) } }
            else { self.sendNotice("Saat pili", body, quiet: true) }
        }
    }

    /// Şarj olurken saate mesaj: şarj başlayınca/ilerleyince dolacağı saat, dolunca "doldu".
    /// Her şarjda en fazla: bir başlangıç, %50 ve %80 eşiklerinde birer güncelleme ve bir "doldu" mesajı.
    func watchChargeCheck(_ v: Int) {
        guard Smart.chargeMsgOn else { return }
        let ud = UserDefaults.standard, a = BatteryLog.all()
        guard BatteryLog.charging(a) || (v >= 100 && ud.integer(forKey: "chgStage") > 0) else {
            if !BatteryLog.charging(a) && v < 95 { ud.set(0, forKey: "chgStage") }   // şarjdan çıktı: sıfırla
            return
        }
        let stage = ud.integer(forKey: "chgStage")   // 0 yok, 1 başladı, 2 %50, 3 %80, 4 doldu
        var next = stage, title = "", body = ""
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"
        func eta() -> String {
            guard let r = BatteryLog.chargePerHour(a), r > 0 else { return "" }
            let h = Double(max(0, 90 - v)) / r + Double(min(100 - v, 10)) / (r / 2)
            return " · \(f.string(from: Date().addingTimeInterval(h * 3600)))'de dolar"
        }
        if v >= 100 && stage < 4 { next = 4; title = "Saat doldu"; body = "Pil %100. Şarjdan çıkarabilirsin." }
        else if v >= 80 && stage < 3 { next = 3; title = "Şarj %\(v)"; body = "Pil %\(v)" + eta() }
        else if v >= 50 && stage < 2 { next = 2; title = "Şarj %\(v)"; body = "Pil %\(v)" + eta() }
        else if stage < 1 { next = 1; title = "Şarj oluyor"; body = "Pil %\(v)" + eta() }
        guard next != stage else { return }
        ud.set(next, forKey: "chgStage")
        // okuma işi bitsin, sonra mesajı gönder
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            guard let self = self else { return }
            if self.up.busy { DispatchQueue.main.asyncAfter(deadline: .now() + 10) { self.sendNotice(title, body, quiet: true) } }
            else { self.sendNotice(title, body, quiet: true) }
        }
    }

    /// "Saati bul" komutu: saat titreşim ayarı kapalıyken de titrer. Başka gönderim sürüyorsa atlanır
    func buzzWatch(log: Bool = false, _ done: @escaping (Bool) -> Void = { _ in }) {
        guard let id = deviceId else { done(false); return }
        // başka gönderim sürüyorsa 3 saniyeye kadar bekle
        func go(_ wait: Int) {
            if up.busy {
                if wait < 10 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { go(wait + 1) } }
                else { if log { Model.keepLog("Saat titretme atlandı: saat meşguldü") }; done(false) }
                return
            }
            up.findBuzz = true
            up.keep(id: id)
            let t0 = Date()
            up.upload(id: id, file: nil, faceId: 0) { ok, m in
                self.up.findBuzz = false
                if log { Model.keepLog(ok ? String(format: "Saat titretme gönderildi (%.1f sn)", Date().timeIntervalSince(t0)) : "Saat titretme gitmedi: " + m) }
                done(ok)
            }
        }
        go(0)
    }

    /// Saatimi bul: saatin kendi "Merhaba, Buradayım" ekranını açan komut (KIE OS'taki ile aynı). Saatte "Dur"a basınca kapanır
    func findWatch() {
        guard deviceId != nil else { status = "Önce saati seç."; statusColor = Color.badText; return }
        busy = true; statusColor = Color.tone(0.6); status = "Saat aranıyor…"
        buzzWatch(log: true) { ok in
            self.busy = false
            self.status = ok ? "Saatinde \"Merhaba, Buradayım\" açıldı. Bulunca saatte Dur'a bas." : "Saate ulaşılamadı: uzakta, kapalı ya da meşgul olabilir. Yaklaşıp yeniden dene."
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    /// Saatlik: hareketsizlik; sabah: uyku özeti; pazar akşamı: haftalık rapor (hepsi sağlık verisini sessizce okur)
    func healthTick() {
        guard let id = deviceId, !busy, !up.busy else { return }
        let ud = UserDefaults.standard, cal = Calendar.current, now = Date()
        let h = cal.component(.hour, from: now)
        let day = cal.ordinality(of: .day, in: .era, for: now) ?? 0
        let wantInact = Smart.inactOn && h >= 9 && h < 21 && now.timeIntervalSince(ud.object(forKey: "sInactAt") as? Date ?? .distantPast) > 3600
        let wantSleep = Smart.sleepSumOn && h >= 7 && h < 13 && ud.integer(forKey: "sSleepDay") != day
        let wantWeek = Smart.weeklyOn && cal.component(.weekday, from: now) == 1 && h >= 20 && ud.integer(forKey: "sWeekDay") != day
        guard wantInact || wantSleep || wantWeek else { return }
        up.upload(id: id, file: nil, faceId: 0, health: true) { ok, _ in
            guard ok else { return }
            var msg: (String, String)?
            if wantWeek {
                ud.set(day, forKey: "sWeekDay")
                let t = Smart.weeklyText()
                ud.set(t, forKey: "sWeekText")
                msg = ("Haftalık rapor", t)
            } else if wantSleep {
                let sl = Smart.sleepFor(day: now)
                if sl > 3600 {
                    ud.set(day, forKey: "sSleepDay")
                    let night = HealthLog.lastNight()
                    let deep = night.filter { $0.stage == 0 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
                    msg = ("Günaydın", "Dün gece \(Smart.hm(sl)) uyudun" + (deep > 0 ? ", derin uyku \(Smart.hm(deep))." : "."))
                }
            } else if wantInact {
                ud.set(now, forKey: "sInactAt")
                let last = HealthLog.steps.filter { now.timeIntervalSince($0.t) <= 3600 }.reduce(0) { $0 + $1.steps }
                if last < 100 { ud.set(now, forKey: "stripMoveAt"); msg = ("Hareket et", "Son bir saatte \(last) adım attın. Biraz kalk, yürü.") }
            }
            if let m = msg { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.sendNotice(m.0, m.1, quiet: true) } }
        }
    }
}

// MARK: - Yedekleme ve paylaşma

struct KadranDoc: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct BackupView: View {
    @ObservedObject var m: Model
    @State var exporting = false
    @State var importing = false
    @State var msg = ""

    @State var fileURL: URL? = nil
    @State var pack: FacePack? = nil
    @State var hasBack = FacePack.hasBack

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let u = fileURL { ShareLink(item: u) { Label("Kadranı paylaş", systemImage: "square.and.arrow.up") }.buttonStyle(.borderedProminent) }
            Text("WhatsApp, Mail ya da AirDrop ile gönderebilirsin. Karşı taraf dosyayı Dosyalar'a kaydeder, bu sayfadan seçer, önce resmini görür. Yazısı, arka planı ve varsa fotoğrafı da gider.")
                .font(.footnote).foregroundColor(.gray)
            Button { exporting = true } label: { Label("Dosyalar'a yedekle", systemImage: "externaldrive") }.buttonStyle(.bordered)
            Button { importing = true } label: { Label("Dosyadan yükle", systemImage: "square.and.arrow.down") }.buttonStyle(.bordered)
            if hasBack { Button { FacePack.undo(m); hasBack = false; msg = "Eski kadranın seçildi." } label: { Label("Eski kadranıma dön", systemImage: "arrow.uturn.backward") }.buttonStyle(.bordered) }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.gray) }
        }
        .onAppear { fileURL = FacePack.write(m); hasBack = FacePack.hasBack }
        .sheet(item: $pack, onDismiss: { fileURL = FacePack.write(m); hasBack = FacePack.hasBack }) { p in FacePackSheet(m: m, pack: p) }
        .fileExporter(isPresented: $exporting, document: KadranDoc(data: (try? JSONEncoder().encode(m.d)) ?? Data()), contentType: .json,
                      defaultFilename: "Kadran-\(Gallery.name(m.d.template) ?? "tasarim")") { r in
            if case .success = r { msg = "Yedeklendi." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, UTType(filenameExtension: "kadran") ?? .data, .data]) { r in
            guard case .success(let u) = r else { return }
            if let p = FacePack.read(u) { msg = ""; pack = p } else { msg = "Bu dosya okunamadı." }
        }
    }
}
