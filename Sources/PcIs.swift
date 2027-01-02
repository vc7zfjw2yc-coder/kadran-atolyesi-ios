import SwiftUI
import UIKit

/// PC'deki Saatim ve Kadran ayarları sayfaları: ayrıntılar (günler, pil, alarm, sayaç, not, kadranın ayarları) PC'ye gider,
/// PC'den gelen işler sırayla yapılır ve sonucu bildirilir. Şifre ve yol PcSaat'in. Yönetici: Ali Kıyak
final class PcIs {
    static let shared = PcIs()
    static let ek = "/g", isEk = "/c"
    private let ud = UserDefaults.standard
    private struct Job { let pc: String, s: Int, o: [String: Any] }
    private var queue: [Job] = [], running: Job?
    /// PC başına yapılan son iş
    private var last: [String: Int] { get { ud.dictionary(forKey: "pcIsSon") as? [String: Int] ?? [:] } set { ud.set(newValue, forKey: "pcIsSon") } }
    private var result: (pc: String, s: Int, h: String)?
    private var sent = ""
    private var paintable: [Int: Bool] = [:], painting = Set<Int>()
    private init() {}

    // MARK: ayrıntı

    private static func ms(_ d: Date) -> Int64 { Int64(d.timeIntervalSince1970 * 1000) }
    /// Uzun kayıt seyreltilir, son okuma kalır
    static func thin(_ a: [BatterySample], _ most: Int = 110) -> [BatterySample] {
        guard a.count > most else { return a }
        let k = Double(a.count - 1) / Double(most - 1)
        return (0..<most).map { a[Int((Double($0) * k).rounded())] }
    }
    func detail(_ now: Date = Date()) -> [String: Any] {
        let m = Model.shared, c = Calendar.current, d = m.d, name = Gallery.name(d.template) ?? ""
        var o: [String: Any] = [:]
        let days = Dictionary(DayLog.all.map { (c.startOfDay(for: $0.day), $0) }, uniquingKeysWith: { a, _ in a }), today = c.startOfDay(for: now)
        o["gunler"] = (0..<7).reversed().compactMap { k -> [String: Any]? in
            guard let t = c.date(byAdding: .day, value: -k, to: today) else { return nil }
            let r = days[t]
            return ["g": PcIs.ms(t), "ad": r?.steps ?? 0, "uy": r?.sleep ?? 0, "nb": r?.bpm ?? 0]
        }
        o["pil"] = PcIs.thin(BatteryLog.all().filter { now.timeIntervalSince($0.t) < 72 * 3600 }).map { [PcIs.ms($0.t), Int64($0.v)] }
        if let a = ud.array(forKey: "pcAlarm") as? [[String: Any]] { o["alarm"] = a }
        let n = PhoneAlarm.names
        o["tel"] = (PhoneAlarm.list ?? []).prefix(8).map { ["m": $0, "n": n[$0] ?? ""] as [String: Any] }
        o["sayac"] = Timers.list.map { t -> [String: Any] in var x: [String: Any] = ["id": t.id, "ad": t.name, "dk": t.minutes]; if let e = t.end { x["bit"] = PcIs.ms(e) }; return x }
        o["not"] = QuickNotes.list.prefix(12).map { x -> [String: Any] in var r: [String: Any] = ["id": x.id, "t": x.text, "an": PcIs.ms(x.at)]; if let f = x.from { r["kim"] = f }; return r }
        o["stil"] = FaceLook.styles
        o["renk"] = FaceLook.pals.enumerated().map { ["no": $0.offset, "ad": $0.element.name, "u": Int($0.element.top), "a": Int($0.element.low)] as [String: Any] }
        if !name.isEmpty {
            var g: [String: Any] = ["ad": name, "yazili": !NumFace.list.contains(name), "kendi": FaceLook.own(name), "foto": FaceLook.picture(d.template) != nil]
            g["boya"] = paints(d)
            if let f = d.look.font { g["yazi"] = f }
            if let b = d.look.bg { g["zemin"] = b }
            g["ac"] = PcIs.switches(d)
            o["gor"] = g
        }
        if let j = m.preview.flatMap({ PcSaat.small($0) }) { o["on"] = j.base64EncodedString() }
        if let r = result { o["pc"] = r.pc; o["is"] = ["s": r.s, "h": r.h] as [String: Any] }
        return o
    }
    /// Arka planı seçilebiliyor mu: kadran bir kez seçimsiz çizilip bakılır
    private func paints(_ d: Design) -> Bool {
        let t = d.template, n = Gallery.name(t) ?? ""
        if n == OwnPicFace.name || FaceLook.apart(t) { return false }
        if FaceLook.own(n) { return true }
        if let v = paintable[t] { return v }
        guard painting.insert(t).inserted else { return true }
        var p = d; p.looks = nil
        let ph = Model.shared.photo
        DispatchQueue.global(qos: .utility).async {
            let ok = autoreleasepool { () -> Bool in let L = Renderer.layout(p, photo: ph); return !LiveSky.has(L) && FaceLook.dark(L.bg) >= FaceLook.enough }
            DispatchQueue.main.async { self.paintable[t] = ok; self.painting.remove(t); if !ok { PcSaat.shared.changed() } }
        }
        return true
    }
    static func switches(_ d: Design) -> [String: Bool] {
        ["date": d.date, "steps": d.steps, "heart": d.heart, "battery": d.battery, "wx": d.showWeather, "wxShort": d.wxShort, "rain": d.showRain, "loc": d.showLoc,
         "missed": d.showMissed, "telPil": d.showTelPil, "fx": d.showFx, "money": d.showMoney]
    }
    static func set(_ d: inout Design, _ v: [String: Bool]) {
        for (k, x) in v {
            switch k {
            case "date": d.date = x
            case "steps": d.steps = x
            case "heart": d.heart = x
            case "battery": d.battery = x
            case "wx": if d.showWeather != x { d.showWeather = x }
            case "wxShort": if d.wxShort != x { d.wxShort = x }
            case "rain": if d.showRain != x { d.showRain = x }
            case "loc": if d.showLoc != x { d.showLoc = x }
            case "missed": if d.showMissed != x { d.showMissed = x }
            case "telPil": if d.showTelPil != x { d.showTelPil = x }
            case "fx": if d.showFx != x { d.showFx = x }
            case "money": if d.showMoney != x { d.showMoney = x }
            default: break
            }
        }
    }
    /// Şifrelenecek ayrıntı; değişmediyse nil
    func pack(force: Bool) -> [String: Any]? {
        var o = detail()
        guard let j = try? JSONSerialization.data(withJSONObject: o, options: .sortedKeys) else { return nil }
        let k = PanoAnahtar(j).konu
        guard force || k != sent else { return nil }
        sent = k
        o["t"] = PcIs.ms(Date())
        return o
    }
    func reset() { sent = ""; result = nil; histSent = "" }

    // MARK: geçmiş (PC'deki Sağlık sayfası)

    static let gecmisEk = "/h"
    private var histSent = "", histAt = Date.distantPast
    func history(_ now: Date = Date()) -> [String: Any] {
        let c = Calendar.current, from = c.date(byAdding: .day, value: -62, to: c.startOfDay(for: now)) ?? now, week = c.date(byAdding: .day, value: -7, to: c.startOfDay(for: now)) ?? now
        var o: [String: Any] = ["hedef": ud.object(forKey: "stepGoal") as? Int ?? 7000]
        o["gun"] = DayLog.all.filter { $0.day >= from }.map { r -> [String: Any] in
            var x: [String: Any] = ["g": PcIs.ms(c.startOfDay(for: r.day)), "ad": r.steps, "km": (r.km * 100).rounded() / 100, "kc": Int(r.kcal), "dk": Int(r.mins), "uy": r.sleep, "nb": r.bpm, "al": r.bpmLow, "us": r.bpmTop, "ox": r.oxygen, "st": r.stress]
            if let d = r.rest { x["di"] = d }
            if let h = r.hours, r.steps > 0 { x["sa"] = h }
            return x
        }
        // uyku: başlangıçtan dakika, süre, evre
        let raw = HealthLog.sleep.filter { $0.t >= from }
        o["uyku"] = raw.isEmpty ? [] : (0..<31).compactMap { k -> [String: Any]? in
            guard let d = c.date(byAdding: .day, value: -k, to: now) else { return nil }
            let n = SleepDetailView.Night(segs: HealthLog.night(endingOn: d))
            guard let b = n.segs.first?.start, n.asleep > 0 else { return nil }
            return ["g": PcIs.ms(c.startOfDay(for: d)), "b": PcIs.ms(b), "p": n.score, "s": n.segs.map { [Int($0.start.timeIntervalSince(b) / 60), max(1, Int($0.end.timeIntervalSince($0.start) / 60)), $0.stage] }] as [String: Any]
        }
        o["nabiz"] = HealthLog.heart.filter { $0.t >= week }.suffix(3000).map { [PcIs.ms($0.t), Int64($0.bpm)] }
        o["vucut"] = HealthLog.body.filter { $0.t >= from }.suffix(1200).map { [PcIs.ms($0.t), Int64($0.stress), Int64($0.spo2)] }
        o["pil"] = PcIs.thin(BatteryLog.all().filter { $0.t >= from }, 700).map { [PcIs.ms($0.t), Int64($0.v)] }
        return o
    }
    /// Sıkıştırılmış geçmiş; en sık 5 dakikada bir ve yalnız değişince
    func packHistory() -> Data? {
        guard histSent.isEmpty || Date().timeIntervalSince(histAt) > 300 else { return nil }
        var o = history()
        guard let j = try? JSONSerialization.data(withJSONObject: o, options: .sortedKeys) else { return nil }
        histAt = Date()
        let k = PanoAnahtar(j).konu
        guard k != histSent else { return nil }
        histSent = k
        o["t"] = PcIs.ms(Date())
        return (try? JSONSerialization.data(withJSONObject: o)).flatMap { try? ($0 as NSData).compressed(using: .zlib) as Data }
    }

    // MARK: işler

    /// PC'nin sıradaki işleri; yapılmış olanlar ve eskiler atlanır
    static func pick(_ q: [[String: Any]], last: Int, now: Date) -> [[String: Any]] {
        q.filter { o in
            guard let s = (o["s"] as? NSNumber)?.intValue, let t = (o["t"] as? NSNumber)?.doubleValue, s > last, o["i"] is String else { return false }
            // saati bulma yalnız o an için istenir
            return abs(now.timeIntervalSince1970 * 1000 - t) < (o["i"] as? String == "bul" ? 3 * 60_000 : 12 * 3_600_000)
        }.sorted { ($0["s"] as! NSNumber).intValue < ($1["s"] as! NSNumber).intValue }
    }
    func got(_ m: [String: Any]) {
        guard let pc = m["pc"] as? String, let q = m["q"] as? [[String: Any]] else { return }
        let l = last[pc] ?? 0, top = q.compactMap { ($0["s"] as? NSNumber)?.intValue }.max() ?? 0
        let new = PcIs.pick(q, last: l, now: Date())
        for o in new {
            let s = (o["s"] as! NSNumber).intValue
            guard running.map({ $0.pc != pc || $0.s != s }) ?? true, !queue.contains(where: { $0.pc == pc && $0.s == s }) else { continue }
            queue.append(Job(pc: pc, s: s, o: o))
        }
        // süresi geçen iş PC'de beklemede kalmasın
        if new.isEmpty, running == nil, queue.isEmpty, top > l { mark(pc, top, "Telefon geç gördü, yeniden bas.") }
        next()
    }
    private func mark(_ pc: String, _ s: Int, _ h: String) {
        if h != "yapılıyor" { var l = last; l[pc] = max(l[pc] ?? 0, s); if l.count > 8 { l = [pc: s] }; last = l }
        result = (pc, s, h)
        PcSaat.shared.pushDetail()
    }
    private func next() {
        guard running == nil, !queue.isEmpty else { return }
        let j = queue.removeFirst()
        running = j
        mark(j.pc, j.s, "yapılıyor")
        run(j.o) { [weak self] h in
            guard let self = self, self.running?.s == j.s else { return }
            self.running = nil
            self.mark(j.pc, j.s, h)
            self.next()
        }
    }
    /// Saat boşalana kadar bekler (iki kez üst üste boş görünmeli: bir iş öbürünü başlatabiliyor)
    private func idle(_ left: Int = 150, _ seen: Int = 0, _ done: @escaping (Bool) -> Void) {
        let m = Model.shared, free = !m.busy && !m.up.busy
        if free, seen >= 1 { done(true); return }
        guard left > 0 else { done(false); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.idle(left - 1, free ? seen + 1 : 0, done) }
    }
    private static let far = "Saate ulaşılamadı. Telefon saatin yanında mı, Kadran Atölyesi açık mı bak."

    private func run(_ o: [String: Any], _ done: @escaping (String) -> Void) {
        let m = Model.shared
        func n(_ k: String) -> Int { (o[k] as? NSNumber)?.intValue ?? 0 }
        func s(_ k: String) -> String { o[k] as? String ?? "" }
        let what = s("i")
        // saate gitmeyen işler
        switch what {
        case "not": done(QuickNotes.add(s("m")) ? "tamam" : "Not boş."); return
        case "notSil": QuickNotes.done(s("id")); done("tamam"); return
        case "sayacSil": Timers.stop(s("id")); Timers.delete(s("id")); done("tamam"); return
        case "sayacEkle":
            let name = String(s("ad").prefix(20)), k = Timers.list.count
            guard !name.isEmpty, n("dk") > 0, n("dk") <= 720 else { done("Adı ve dakikayı yaz."); return }
            Timers.save(MyTimer(name: name, minutes: n("dk"), icon: 8, color: k % Timers.bright.count)); done("tamam"); return
        case "sayacBas":
            Timers.start(s("id"))
            done(Timers.list.first { $0.id == s("id") }?.end != nil ? "tamam" : Timers.note.isEmpty ? "Sayaç başlamadı." : Timers.note); return
        case "sayacDur": Timers.stop(s("id")); done("tamam"); return
        case "ayar" where o["gonder"] as? Bool != true: done(look(o) ?? "tamam"); return
        default: break
        }
        guard m.deviceId != nil else { done("Telefonda önce saati seç."); return }
        idle { free in
            guard free else { done("Saat meşgul, biraz sonra yeniden dene."); return }
            switch what {
            case "bul": m.buzzWatch(log: true) { done($0 ? "tamam" : PcIs.far) }
            case "hava":
                m.sendWeather()
                self.idle { _ in done(m.statusColor == Color.okText ? "tamam" : m.status) }
            case "oku":
                self.alarms(nil) { ok in
                    guard ok else { done(PcIs.far); return }
                    self.idle { _ in m.readHealth(); self.idle { _ in done(m.statusColor == Color.okText ? "tamam" : PcIs.far) } }
                }
            case "alarm":
                let h = n("sa"), d = n("d")
                guard h >= 0, h < 24, d >= 0, d < 60 else { done("Saat yanlış."); return }
                self.alarms((n("no"), h, d, String(s("ad").prefix(16)), o["ac"] as? Bool ?? true)) { done($0 ? "tamam" : PcIs.far) }
            case "ayar":
                if let e = self.look(o) { done(e); return }
                m.send()
                guard m.busy else { self.ud.set(true, forKey: "facePending"); done(m.status); return }
                self.idle { _ in
                    let ok = m.statusColor == Color.okText
                    if !ok { self.ud.set(true, forKey: "facePending") }
                    done(ok ? "tamam" : "Saate ulaşılamadı, birkaç dakika sonra yeniden denenecek.")
                }
            default: done("Bu işlem için Kadran Atölyesi'ni güncelle.")
            }
        }
    }
    /// Seçili kadranın yazı, arka plan ve görünenleri; hata varsa yazısı döner
    private func look(_ o: [String: Any]) -> String? {
        let m = Model.shared
        var d = m.d
        guard let n = o["kadran"] as? String, Gallery.name(d.template) == n else { return "Telefonda başka kadran seçilmiş, sayfayı yeniden aç." }
        let f = (o["yazi"] as? NSNumber)?.intValue, b = (o["zemin"] as? NSNumber)?.intValue
        var l = d.look
        l.font = f.flatMap { $0 > 0 && FaceLook.styles.indices.contains($0) ? $0 : nil }
        l.bg = b.flatMap { FaceLook.pals.indices.contains($0) || ($0 == FaceLook.photo && FaceLook.picture(d.template) != nil) ? $0 : nil }
        if l != d.look { d.look = l }
        PcIs.set(&d, (o["ac"] as? [String: Any] ?? [:]).compactMapValues { ($0 as? NSNumber)?.boolValue })
        if d.showMissed != m.d.showMissed { MissedCalls.count = 0 }
        if d.showTelPil { UIDevice.current.isBatteryMonitoringEnabled = true }
        let money = d.showFx && !m.d.showFx
        m.d = d
        if money { FX.fetch { m.render() } }
        // yeni resim çizilince PC'ye gider
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { PcSaat.shared.pushDetail() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { PcSaat.shared.pushDetail() }
        return nil
    }
    /// Saatin alarmlarını okur; istenirse önce birini yazar (0: yeni). Bilinmeyen alanlar saatteki gibi kalır
    private func alarms(_ w: (no: Int, h: Int, m: Int, name: String, on: Bool)?, _ done: @escaping (Bool) -> Void) {
        var got: [WatchAlarm]?, good = true
        WatchAlarms.talk({ t in
            guard let w = w else { got = WatchAlarms.list(t); return }
            if w.no == 0 {
                var a = WatchAlarm(); a.hour = w.h; a.minute = w.m; a.on = true; a.name = w.name.isEmpty ? "Alarm" : w.name
                good = WatchAlarms.add(t, a) != nil
            } else if var a = WatchAlarms.list(t)?.first(where: { $0.number == w.no }) {
                a.hour = w.h; a.minute = w.m; a.on = w.on; if a.kind == 4, !w.name.isEmpty { a.name = w.name }
                good = WatchAlarms.write(t, a)
            } else { good = false }
            got = WatchAlarms.list(t)
        }) { ok, _ in
            if ok, let all = got {
                // uygulamanın kendi kurdukları (sayaç, yedek alarm) burada görünmez
                let own = Set((self.ud.array(forKey: "telYerler") as? [Int] ?? []) + (self.ud.array(forKey: "timSlots") as? [Int] ?? []) + [LeftAlarm.slot])
                let l = all.filter { !own.contains($0.number) }.sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
                GoodNight.note(l)
                self.ud.set(l.map { ["no": $0.number, "s": $0.hour, "d": $0.minute, "ad": $0.name, "ac": $0.on, "gun": Int($0.days & 0x7f)] as [String: Any] }, forKey: "pcAlarm")
            }
            done(ok && good && got != nil)
        }
    }
}

extension FaceCheck {
    static func pcIs(_ lines: inout [String]) {
        let now = Date(), t = now.timeIntervalSince1970 * 1000
        let q: [[String: Any]] = [["s": 5, "t": t, "i": "not"], ["s": 3, "t": t, "i": "hava"], ["s": 4, "t": t - 200_000, "i": "bul"], ["s": 2, "t": t, "i": "oku"], ["s": 6, "t": t - 50_000_000, "i": "hava"]]
        let p = PcIs.pick(q, last: 2, now: now).compactMap { $0["s"] as? Int }
        var d = Design(); d.template = Gallery.all.first { $0.name == PackFace.trip }!.template
        var v = PcIs.switches(d); v["steps"] = false; v["loc"] = true; PcIs.set(&d, v)
        let o = PcIs.shared.detail(now), h = PcIs.shared.history(now), z = PcIs.shared.packHistory()
        lines.append("PCGECMIS|\(h.keys.sorted())|gün \((h["gun"] as? [Any])?.count ?? 0)|json \(JSONSerialization.isValidJSONObject(h))|sıkışık \(z?.count ?? 0)|ikinci kez \(PcIs.shared.packHistory() == nil)")
        lines.append("PCIS|sıra \(p == [3, 5])|aç kapa \(!d.steps && d.showLoc && PcIs.switches(d) == v)|json \(JSONSerialization.isValidJSONObject(o))|\((try? JSONSerialization.data(withJSONObject: o).count) ?? 0)|\(o.keys.sorted())|\(o["gor"] ?? "")|seyrek \(PcIs.thin((0..<500).map { BatterySample(t: now.addingTimeInterval(Double($0)), v: $0 % 100) }).count)")
    }
}
