import CoreLocation
import Photos
import SwiftUI
import UIKit
import WidgetKit

// Yedinci paket (31.12.2026): Su halkası, Fatura günü, Hafta planı, Yıl çubuğu, İyi geceler, Ay özeti, Geçen yıl bugün, Çıkış sayacı. Yönetici: Ali Kıyak

/// Kendiliğinden gelen kadranlar: gelirken eski kadran saklanır, bitince o döner. O sırada elle başka kadran seçildiyse ona dokunulmaz
enum FaceTurn {
    private static var ud: UserDefaults { .standard }
    private static var backs: [String: Int] { get { ud.dictionary(forKey: "donusler") as? [String: Int] ?? [:] } set { ud.set(newValue, forKey: "donusler") } }
    static func template(_ n: String) -> Int? { Gallery.all.first { $0.name == n }?.template }
    static func has(_ n: String) -> Bool { backs[n] != nil }
    static func start(_ n: String) {
        guard let t = template(n), Model.shared.deviceId != nil else { return }
        let now = Model.shared.d.template
        guard now != t else { return }
        backs[n] = now
        Model.keepLog("\(n) kendiliğinden geliyor")
        Modes.show(t)
    }
    /// Bu kadrana dönecek olanlar artık b'ye döner
    static func replace(_ t: Int, _ b: Int) {
        for (k, v) in backs where v == t { backs[k] = b }
        if var h = HomeWay.trip, h.back == t { h.back = b; HomeWay.trip = h }
        if ud.object(forKey: "sLastDayFace") as? Int == t { ud.set(b, forKey: "sLastDayFace") }
        if ud.object(forKey: "planBack") as? Int == t { ud.set(b, forKey: "planBack") }
    }
    static func end(_ n: String) {
        guard let b = backs[n], let t = template(n) else { return }
        backs[n] = nil
        replace(t, b)
        guard Model.shared.d.template == t, Gallery.name(b) != nil else { return }
        Model.keepLog("\(n) bitti, eski kadran dönüyor")
        Modes.show(b)
    }
}

// MARK: - Su halkası
enum Water {
    static let tag = "suhalka"
    private static var ud: UserDefaults { .standard }
    private static var sent = -1, last = ""
    /// Gün numarası → içilen miktarlar (ml), sırayla
    private static var log: [String: [Int]] { get { ud.dictionary(forKey: "suLog") as? [String: [Int]] ?? [:] } set { ud.set(newValue, forKey: "suLog") } }
    static func drinks(_ day: Int = WaterCardState.dayNo()) -> [Int] { log[String(day)] ?? [] }
    static var ml: Int { drinks().reduce(0, +) }
    static var goal: Int { get { max(500, ud.object(forKey: "suHedef") as? Int ?? 2500) } set { ud.set(newValue, forKey: "suHedef"); push(); PackFace.changed(PackFace.water) } }
    static var sizes: [Int] { get { let a = ud.array(forKey: "suMiktar") as? [Int] ?? []; return a.count == 3 ? a : [100, 250, 500] } set { ud.set(newValue, forKey: "suMiktar"); push() } }
    static var state: WaterCardState { var s = WaterCardState(); s.ml = ml; s.goal = goal; s.day = WaterCardState.dayNo(); s.sizes = sizes; return s }
    static func add(_ n: Int) {
        guard n > 0, n <= 3000, ml + n <= 20000 else { return }
        let d = WaterCardState.dayNo()
        var l = log.filter { (Int($0.key) ?? 0) > d - 60 }; l[String(d), default: []].append(n); log = l
        changed()
    }
    static func undo() { var l = log; let k = String(WaterCardState.dayNo()); guard var a = l[k], !a.isEmpty else { return }; a.removeLast(); l[k] = a; log = l; changed() }
    private static func changed() { push(); if Gallery.name(Model.shared.d.template) == PackFace.water { Model.shared.render() }; tick(); Model.shared.objectWillChange.send() }
    /// Saatteki iki sayı: halkanın dolusu (0…9) ve yüzde. Hedef dolunca halka 9 olur, sayının üstüne işaret gelir
    static func value(_ s: WaterCardState) -> (Int, Int) { s.percent >= 100 ? (9, 99) : (min(8, Int((Double(s.percent) / 100 * 9).rounded())), s.percent) }
    static func tick() {
        push()
        guard LiveText.onFace.water, !Coach.active else { return }
        let v = value(state), k = v.0 * 100 + v.1
        guard k != sent else { return }
        if Model.shared.busy { DispatchQueue.main.asyncAfter(deadline: .now() + 5) { if !Model.shared.busy { tick() } }; return }
        sent = k; Model.shared.sendLive()
    }
    static func push() {
        let p = state.packed
        guard p != last else { return }
        last = p; TimerLink.water.write(p); WidgetCenter.shared.reloadTimelines(ofKind: "SuHalkasi")
    }
}

// MARK: - Çıkış sayacı
enum ExitClock {
    static let tag = "cikis"
    static var test: Int?
    private static var ud: UserDefaults { .standard }
    private static var sent = -1
    static var auto: Bool { get { ud.bool(forKey: "cikisKendi") } set { ud.set(newValue, forKey: "cikisKendi"); if !newValue { FaceTurn.end(PackFace.exit) }; tick() } }
    static var left: Int? { test ?? ShiftClock.left() }
    static func value(_ n: Int?) -> (Int, Int) { let m = max(0, n ?? 0); return (min(23, m / 60), m % 60) }
    static var key: String { ShiftClock.hours.isEmpty ? "saat" : left != nil ? "s\(Int(ShiftClock.active()?.end.timeIntervalSince1970 ?? 0))" : "y\(Int(ShiftClock.next().first?.start.timeIntervalSince1970 ?? 0))" }
    static func tick() {
        let now = left != nil ? Int(ShiftClock.active()?.end.timeIntervalSince1970 ?? 0) : 0
        if auto, now > 0, ud.integer(forKey: "cikisVardiya") != now { ud.set(now, forKey: "cikisVardiya"); FaceTurn.start(PackFace.exit) }
        if now == 0, FaceTurn.has(PackFace.exit) { FaceTurn.end(PackFace.exit) }
        guard LiveText.onFace.exit, let n = left, !Model.shared.busy, !Coach.active else { return }
        // son bir saatte her dakika, önce iki dakikada bir: saatin pili boşuna gitmesin
        guard n != sent, sent < 0 || n <= 60 || abs(n - sent) >= 2 else { return }
        sent = n; Model.shared.sendLive()
    }
}

// MARK: - İyi geceler
enum GoodNight {
    private static var ud: UserDefaults { .standard }
    static var auto: Bool { get { ud.bool(forKey: "geceKendi") } set { ud.set(newValue, forKey: "geceKendi"); if !newValue { FaceTurn.end(PackFace.night) }; tick() } }
    static var from: Int { get { ud.object(forKey: "geceBas") as? Int ?? 22 * 60 } set { ud.set(newValue, forKey: "geceBas") } }
    static var to: Int { get { ud.object(forKey: "geceSon") as? Int ?? 7 * 60 } set { ud.set(newValue, forKey: "geceSon") } }
    static func inside(_ now: Date = Date()) -> Bool { let c = Calendar.current.dateComponents([.hour, .minute], from: now), m = (c.hour ?? 0) * 60 + (c.minute ?? 0); return from <= to ? m >= from && m < to : m >= from || m < to }
    /// Gece yarısından sonra da aynı "yarın"
    static func day(_ now: Date) -> Date { let c = Calendar.current; return c.component(.hour, from: now) < 12 ? now : c.date(byAdding: .day, value: 1, to: now) ?? now }
    /// Saatin her gün çalan ilk alarmı (son okunan liste)
    static var alarm: Int? { get { ud.object(forKey: "geceAlarm") as? Int } set { ud.set(newValue, forKey: "geceAlarm") } }
    static func note(_ l: [WatchAlarm]) { alarm = l.filter { $0.on && $0.days == 0x7f }.map { $0.hour * 60 + $0.minute }.filter { $0 >= 180 && $0 < 720 }.min() }
    private static var reading = false
    static func rows(_ now: Date) -> [(String, String)] {
        let d = day(now), c = Calendar.current, k = DayBell.left(d, ud.object(forKey: "xAt") as? Date ?? now), fc = ud.array(forKey: "xFc") as? [[Int]] ?? []
        var o: [(String, String)] = [("Hava", fc.indices.contains(k) && fc[k].count >= 3 ? "\(fc[k][2])° / \(fc[k][1])°" : "—")]
        if let j = WorkPlan.day(d).first(where: { !c.isDate(d, inSameDayAs: now) || $0.at > now }) { o.append(("İlk iş", DayBell.text(j.at, "HH:mm ") + j.name)) }
        else if let s = ShiftClock.span(d, ShiftClock.hours) { o.append((s.name, DayBell.text(s.start, "HH:mm"))) }
        else { o.append(("İlk iş", "Yok")) }
        o.append(("Alarm", alarm.map { String(format: "%02d:%02d", $0 / 60, $0 % 60) } ?? "Yok"))
        return o
    }
    static func tick() {
        guard auto || FaceTurn.has(PackFace.night) else { return }
        let now = Date(), key = Prayer.dayKey(day(now))
        if auto, inside(now), ud.string(forKey: "geceGun") != key, !reading, Model.shared.deviceId != nil, !Model.shared.busy {
            // önce saatin alarmları okunur, sonra kadran gelir
            reading = true
            var got: [WatchAlarm]?
            WatchAlarms.talk({ got = WatchAlarms.list($0)?.filter { $0.number != LeftAlarm.slot } }) { ok, _ in
                reading = false
                if ok, let g = got { note(g) }
                ud.set(key, forKey: "geceGun"); FaceTurn.start(PackFace.night)
            }
        }
        if !inside(now), FaceTurn.has(PackFace.night) { FaceTurn.end(PackFace.night) }
    }
}

// MARK: - Ay özeti
enum MonthSum {
    private static var ud: UserDefaults { .standard }
    static let at = ["Ocak'ta", "Şubat'ta", "Mart'ta", "Nisan'da", "Mayıs'ta", "Haziran'da", "Temmuz'da", "Ağustos'ta", "Eylül'de", "Ekim'de", "Kasım'da", "Aralık'ta"]
    static var auto: Bool { get { ud.bool(forKey: "ayKendi") } set { ud.set(newValue, forKey: "ayKendi"); if !newValue { FaceTurn.end(PackFace.month) }; tick() } }
    /// Ayın ilk haftasında geçen ay, sonra bu ay
    static func month(_ now: Date = Date()) -> Date { let c = Calendar.current; return c.component(.day, from: now) <= 7 ? c.date(byAdding: .month, value: -1, to: now) ?? now : now }
    private static func key(_ d: Date) -> String { String(Prayer.dayKey(d).prefix(7)) }
    /// Ayın yakıtı Araçlarım'dan geldikçe saklanır: ay dönünce sıfırlanmış rakam görünmesin
    static func keep() {
        guard let d = CarCost.data, d.tl > 0, let at = CarDays.date(d.day) else { return }
        var a = ud.dictionary(forKey: "ayYakit") as? [String: Int] ?? [:]
        if a[key(at)] != d.tl { a[key(at)] = d.tl; ud.set(a, forKey: "ayYakit") }
    }
    static func rows(_ now: Date) -> [(String, String)] {
        let c = Calendar.current, m = month(now), g = Digest(days: DayLog.all.filter { c.isDate($0.day, equalTo: m, toGranularity: .month) }, sports: [], goal: 1)
        let y = (ud.dictionary(forKey: "ayYakit") as? [String: Int] ?? [:])[key(m)]
        return [("Adım", g.steps > 0 ? WeekSum.n(g.steps) : "—"), ("Uyku", g.sleep > 0 ? WeekSum.hm(g.sleep) : "—"), ("Yakıt", y.map { CarCost.money($0) } ?? "—")]
    }
    static func tick() {
        keep()
        guard auto || FaceTurn.has(PackFace.month) else { return }
        let c = Calendar.current, now = Date(), first = c.component(.day, from: now) == 1 && c.component(.hour, from: now) >= 7
        if auto, first, ud.string(forKey: "ayGeldi") != key(now) { ud.set(key(now), forKey: "ayGeldi"); DayLog.refresh(); FaceTurn.start(PackFace.month) }
        if !first, FaceTurn.has(PackFace.month) { FaceTurn.end(PackFace.month) }
    }
}

// MARK: - Hafta planı
enum WeekPlan {
    private static var ud: UserDefaults { .standard }
    private static var asked = Date.distantPast
    struct Row { let day: String, shift: String, temp: String, jobs: Int, off: Bool }
    /// Yedi günlük en yüksek sıcaklık günde bir kez alınır: tahmin oynadıkça kadran yüklenmesin
    static func fetch() {
        let k = Prayer.dayKey(Date())
        guard (ud.dictionary(forKey: "haftaHava")?["gun"] as? String) != k, Date().timeIntervalSince(asked) > 900, ud.object(forKey: "lat") != nil else { return }
        asked = Date()
        let s = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.3f&longitude=%.3f&daily=temperature_2m_max&forecast_days=7&timezone=auto", locale: Locale(identifier: "en_US_POSIX"), ud.double(forKey: "lat"), ud.double(forKey: "lon"))
        guard let u = URL(string: s) else { return }
        URLSession.shared.dataTask(with: u) { d, _, _ in
            guard let d = d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let a = (j["daily"] as? [String: Any])?["temperature_2m_max"] as? [Any] else { return }
            let t = a.map { Int((($0 as? NSNumber)?.doubleValue ?? 0).rounded()) }
            DispatchQueue.main.async { ud.set(["gun": k, "derece": t], forKey: "haftaHava"); PackFace.changed(PackFace.week) }
        }.resume()
    }
    static func rows(_ now: Date) -> [Row] {
        let c = Calendar.current, h = ud.dictionary(forKey: "haftaHava"), t = h?["gun"] as? String == Prayer.dayKey(now) ? h?["derece"] as? [Int] ?? [] : []
        return (0..<7).compactMap { i in
            guard let d = c.date(byAdding: .day, value: i, to: now) else { return nil }
            let n = ShiftClock.name(d) ?? "", off = n.isEmpty || ShiftClock.span(d, ShiftClock.hours) == nil && !ShiftClock.hours.isEmpty
            return Row(day: DayBell.text(d, "EEE"), shift: n.isEmpty ? (c.isDateInWeekend(d) ? "Hafta sonu" : "—") : n, temp: t.indices.contains(i) ? "\(t[i])°" : "", jobs: WorkPlan.day(d).count, off: off)
        }
    }
    static var key: String { Prayer.dayKey(Date()) + rows(Date()).map { "\($0.shift)\($0.jobs)\($0.temp)" }.joined() }
}

// MARK: - Geçen yıl bugün
/// Galerideki önceki yılların aynı gününde çekilmiş fotoğraf. Fotoğraflar telefondan çıkmaz, yalnız saate gider
enum Memory {
    struct Pick: Codable, Equatable { var id: String, date: Date, day: String }
    private static var ud: UserDefaults { .standard }
    static let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("gecenyil.jpg")
    static var pick: Pick? { get { ud.data(forKey: "gecenYil").flatMap { try? JSONDecoder().decode(Pick.self, from: $0) } } set { ud.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "gecenYil") } }
    static var never: [String] { get { ud.stringArray(forKey: "gecenYilYok") ?? [] } set { ud.set(Array(newValue.suffix(500)), forKey: "gecenYilYok") } }
    static var allowed: Bool { let s = PHPhotoLibrary.authorizationStatus(for: .readWrite); return s == .authorized || s == .limited }
    static var asked: Bool { PHPhotoLibrary.authorizationStatus(for: .readWrite) != .notDetermined }
    private static var working = false, tried = Date.distantPast
    static func ask(_ done: @escaping (Bool) -> Void) { PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in DispatchQueue.main.async { done(allowed) } } }
    /// Aynı gün; yoksa bir, iki, üç gün yakını. Ekran görüntüsü ve video alınmaz
    static func find(_ now: Date) -> [PHAsset] {
        let c = Calendar.current, y = c.component(.year, from: now), skip = Set(never)
        for near in 0...3 {
            var p: [NSPredicate] = []
            for back in 1...20 {
                guard let same = c.date(byAdding: .year, value: -back, to: c.startOfDay(for: now)), y - back > 1990 else { continue }
                for off in near == 0 ? [0] : [-near, near] { if let a = c.date(byAdding: .day, value: off, to: same), let b = c.date(byAdding: .day, value: 1, to: a) { p.append(NSPredicate(format: "creationDate >= %@ AND creationDate < %@", a as NSDate, b as NSDate)) } }
            }
            let o = PHFetchOptions()
            o.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: p); o.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            var out: [PHAsset] = []
            PHAsset.fetchAssets(with: .image, options: o).enumerateObjects { a, _, _ in if !a.mediaSubtypes.contains(.photoScreenshot), !skip.contains(a.localIdentifier) { out.append(a) } }
            if !out.isEmpty { return out }
        }
        return []
    }
    /// other: bugün için başka bir fotoğraf
    static func choose(other: Bool = false, _ done: ((Bool) -> Void)? = nil) {
        guard allowed, !working else { done?(false); return }
        working = true
        let now = Date(), was = pick
        DispatchQueue.global(qos: .userInitiated).async {
            let a = find(now)
            var i = a.isEmpty ? 0 : (Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0) * 7 % a.count
            if other, let w = was, let k = a.firstIndex(where: { $0.localIdentifier == w.id }) { i = (k + 1) % a.count }
            guard a.indices.contains(i) else { DispatchQueue.main.async { working = false; if var w = was { w.day = Prayer.dayKey(now); pick = w }; done?(false) }; return }
            let o = PHImageRequestOptions(); o.isNetworkAccessAllowed = true; o.deliveryMode = .highQualityFormat; o.isSynchronous = true; o.resizeMode = .exact
            var im: UIImage?
            PHImageManager.default().requestImage(for: a[i], targetSize: CGSize(width: 1000, height: 1000), contentMode: .aspectFill, options: o) { x, _ in im = x }
            let ok = im?.downsized(maxSide: 1100).jpegData(compressionQuality: 0.88).map { (try? $0.write(to: file)) != nil } ?? false
            DispatchQueue.main.async {
                working = false
                if ok { pick = Pick(id: a[i].localIdentifier, date: a[i].creationDate ?? now, day: Prayer.dayKey(now)); PackFace.changed(PackFace.memory) }
                done?(ok)
            }
        }
    }
    static func ban() { if let p = pick { never.append(p.id) } }
    static func tick() {
        guard PackFace.on(PackFace.memory), allowed, pick?.day != Prayer.dayKey(Date()), Calendar.current.component(.hour, from: Date()) >= 6, Date().timeIntervalSince(tried) > 1800 else { return }
        tried = Date(); choose()
    }
    static func text(_ p: Pick, _ now: Date) -> String {
        let c = Calendar.current, n = c.component(.year, from: now) - c.component(.year, from: p.date), same = c.component(.day, from: now) == c.component(.day, from: p.date) && c.component(.month, from: now) == c.component(.month, from: p.date)
        return same ? "\(max(1, n)) yıl önce bugün" : DayBell.text(p.date, "d MMMM yyyy")
    }
}

// MARK: - Kadranlar
extension PackFace {
    static func tick7() { Water.tick(); ExitClock.tick(); GoodNight.tick(); MonthSum.tick(); Memory.tick(); if on(week) { WeekPlan.fetch() } }

    /// "Hava … 4°" kutusu
    private static func line(_ b: Bitmap, _ y: CGFloat, _ a: String, _ v: String, _ tint: UIColor) {
        box(b, CGRect(x: 34, y: y, width: 342, height: 60), 20, UIColor(white: 1, alpha: 0.13))
        Renderer.drawText(b, a, sys(20, .regular), 54, y + 37, tint)
        let f = fit(v, 23, .semibold, 306 - Renderer.advance(sys(20, .regular), a) - 16, least: 16)
        right(b, f.1, f.0, 358, y + 38, white)
    }

    // MARK: 10 · Su halkası
    static func waterFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(28, 104, 224), Draw.rgb(16, 72, 168)], [0, 1]), c = bg.ctx, p = CGPoint(x: 205, y: 303), R: CGFloat = 86, s = Water.state, v = Water.value(s)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, UIColor(white: 1, alpha: 0.85))
        c.setLineWidth(26); c.setStrokeColor(UIColor(white: 1, alpha: 0.28).cgColor); c.addArc(center: p, radius: R, startAngle: 0, endAngle: 2 * .pi, clockwise: false); c.strokePath()
        let f = sys(46, .bold), n = Draw.Digits(f, white), a = Int(Renderer.advance(f, "%")), x = 205 - (a + 3 + 2 * n.w) / 2
        Renderer.drawText(bg, "%", f, CGFloat(x), 319, white)
        let num = n.item(x + a + 3 + 2 * n.w, 319, LiveText.typeMissed, Align.right, v.1); num.tag = Water.tag; L.items.append(num)
        // halka on resimle dolar; sonuncusu hedef tamam işareti
        let S = 206, o = CGPoint(x: S / 2, y: S / 2)
        let rings: [Bitmap] = (0...9).map { k in
            let b = Bitmap(S, S), g = b.ctx
            g.setLineWidth(26); g.setLineCap(.round); g.setStrokeColor(white.cgColor)
            if k > 0 { g.addArc(center: o, radius: R, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * CGFloat(k) / 9, clockwise: false); g.strokePath() }
            if k == 9 {
                Draw.dot(g, o.x, o.y, 60, 60, white)
                g.setStrokeColor(Draw.rgb(28, 104, 224).cgColor); g.setLineWidth(13); g.setLineJoin(.round)
                g.move(to: CGPoint(x: o.x - 26, y: o.y + 2)); g.addLine(to: CGPoint(x: o.x - 7, y: o.y + 22)); g.addLine(to: CGPoint(x: o.x + 28, y: o.y - 20)); g.strokePath()
            }
            return b
        }
        let ring = Renderer.Item(6, rings, Int(p.x) - S / 2, Int(p.y) - S / 2, type: LiveText.typeCity, align: Align.left, dw: S, dh: S, sample: v.0); ring.tag = Water.tag; L.items.append(ring)
        mid(bg, "Hedef " + WaterCardState.liter(s.goal) + " L", sys(22, .semibold), 205, 444, white)
        return L
    }

    // MARK: 11 · Fatura günü
    static func billFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(58, 20, 32), Draw.rgb(18, 9, 13), Draw.rgb(74, 26, 40)], [0, 0.6, 1]), soft = Draw.rgb(232, 190, 196), a = Money.bills.map { Money.upcoming($0) } ?? []
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        guard let b = a.first, let n = Money.daysLeft(b.due) else {
            Gallery.symAny(bg, [Money.bills == nil ? "doc.text.fill" : "checkmark.circle.fill"], 60, soft, cx: 205, cy: 268)
            mid(bg, Money.bills == nil ? "Fatura bilgisi yok" : "Yaklaşan fatura yok", sys(23, .semibold), 205, 350, white)
            if Money.bills == nil { mid(bg, "Fatura Takip'te \u{231A}\u{FE0E} Saate'ye bas", sys(17, .regular), 205, 380, soft) }
            return L
        }
        mid(bg, "Sıradaki fatura", sys(18, .regular), 205, 210, soft)
        let f = fit(b.n, 32, .semibold, 320, least: 20); mid(bg, f.1, f.0, 205, 248, white)
        mid(bg, DayBell.word(n), sys(62, .bold), 205, 314, n <= 1 ? Draw.rgb(255, 110, 100) : Draw.rgb(255, 179, 160))
        mid(bg, Money.tl(b.a) + " · " + (Money.date(b.due).map { DayBell.text($0) } ?? ""), sys(22, .medium), 205, 352, white)
        if a.count > 1 { box(bg, CGRect(x: 44, y: 374, width: 322, height: 52), 18, UIColor(white: 1, alpha: 0.13)); let g = fit(a[1].n, 20, .semibold, 170); Renderer.drawText(bg, g.1, g.0, 62, 407, white); right(bg, Money.date(a[1].due).map { DayBell.text($0) } ?? "", sys(19, .regular), 348, 407, soft) }
        return L
    }

    // MARK: 12 · Hafta planı
    static func weekFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(20, 27, 48), Draw.rgb(11, 13, 22)], [0, 1]), soft = Draw.rgb(176, 186, 214)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 76, 96)
        for (i, r) in WeekPlan.rows(now).enumerated() {
            let y = 122 + CGFloat(i) * 47, one = i == 0
            if one { box(bg, CGRect(x: 26, y: y, width: 358, height: 43), 15, Draw.rgb(108, 82, 232)) }
            let b = y + 29
            Renderer.drawText(bg, r.day, sys(22, .bold), 42, b, white)
            let f = fit(r.shift, 21, one ? .semibold : .regular, 126, least: 15); Renderer.drawText(bg, f.1, f.0, 104, b, r.off && !one ? soft : white)
            right(bg, r.temp, sys(22, .semibold), 288, b, white)
            if r.jobs > 0 { right(bg, "\(r.jobs) iş", sys(20, .regular), 368, b, one ? white : soft) }
        }
        return L
    }

    // MARK: 13 · Yıl çubuğu
    static func yearNumbers(_ now: Date) -> (year: Int, percent: Int, left: Int, part: CGFloat) {
        let c = Calendar(identifier: .gregorian), y = c.component(.year, from: now), n = c.ordinality(of: .day, in: .year, for: now) ?? 1, all = c.range(of: .day, in: .year, for: now)?.count ?? 365
        return (y, n * 100 / all, all - n + 1, CGFloat(n) / CGFloat(all))
    }
    static func yearFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(16, 48, 44), Draw.rgb(8, 19, 18), Draw.rgb(20, 74, 64)], [0, 0.6, 1]), soft = Draw.rgb(170, 220, 206), v = yearNumbers(now)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        mid(bg, "%\(v.percent)", sys(76, .bold), 205, 266, white)
        mid(bg, v.left == 1 ? "\(v.year) bitiyor" : "\(v.year) yılı", sys(21, .regular), 205, 300, soft)
        box(bg, CGRect(x: 42, y: 324, width: 326, height: 30), 15, UIColor(white: 1, alpha: 0.18))
        box(bg, CGRect(x: 42, y: 324, width: max(30, 326 * v.part), height: 30), 15, Draw.rgb(95, 224, 176))
        mid(bg, v.left == 1 ? "Yılın son günü" : "Yeni yıla \(v.left) gün", sys(25, .semibold), 205, 402, white)
        return L
    }

    // MARK: 14 · İyi geceler
    static func nightFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(10, 13, 36), Draw.rgb(7, 8, 16), Draw.rgb(28, 31, 74)], [0, 0.6, 1]), soft = Draw.rgb(197, 201, 255)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 168, soft)
        let c = Calendar.current, d = GoodNight.day(now)
        Gallery.symAny(bg, ["moon.stars.fill"], 22, Draw.rgb(255, 224, 138), cx: 140, cy: 199)
        Renderer.drawText(bg, c.isDate(d, inSameDayAs: now) ? "Bugün" : "Yarın", sys(23, .semibold), 164, 207, soft)
        for (i, r) in GoodNight.rows(now).enumerated() { line(bg, 224 + CGFloat(i) * 70, r.0, r.1, soft) }
        return L
    }

    // MARK: 15 · Ay özeti
    static func monthFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(53, 32, 74), Draw.rgb(18, 12, 26), Draw.rgb(70, 40, 95)], [0, 0.6, 1]), soft = Draw.rgb(222, 196, 240), m = Calendar.current.component(.month, from: MonthSum.month(now))
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 168, soft)
        mid(bg, MonthSum.at[m - 1], sys(25, .semibold), 205, 208, white)
        for (i, r) in MonthSum.rows(now).enumerated() { line(bg, 224 + CGFloat(i) * 70, r.0, r.1, soft) }
        return L
    }

    // MARK: 16 · Geçen yıl bugün
    static func memoryFace() -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, p = Memory.pick
        Renderer.linear(c, [Draw.rgb(70, 54, 44), Draw.rgb(24, 20, 18)], [0, 1], .zero, CGPoint(x: 0, y: H))
        let im = p == nil ? nil : UIImage(contentsOfFile: Memory.file.path)?.cgImage
        if let im = im {
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            bg.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) * 0.4, width: w, height: h))
            Renderer.linear(c, [UIColor(white: 0, alpha: 0.55), UIColor(white: 0, alpha: 0.28), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.65)], [0, 0.32, 0.46, 0.78, 1], .zero, CGPoint(x: 0, y: H))
            mid(bg, Memory.text(p!, now), sys(24, .semibold), 205, 462, white)
        } else {
            Gallery.symAny(bg, ["photo.on.rectangle.angled", "photo"], 74, UIColor(white: 1, alpha: 0.7), cx: 205, cy: 300)
            mid(bg, Memory.allowed ? "Bu günlerde fotoğraf yok" : "Fotoğraf izni ver", sys(21, .medium), 205, 392, UIColor(white: 1, alpha: 0.85))
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, 24, .semibold, 62, white)
        clock(&L, 104, 158)
        return L
    }

    // MARK: 17 · Çıkış sayacı
    static func exitFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(40, 40, 45), Draw.rgb(10, 10, 12)], [0, 1]), soft = Draw.rgb(178, 178, 186), orange = Draw.rgb(255, 179, 71)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        guard let n = ExitClock.left else {
            Gallery.symAny(bg, ["briefcase.fill"], 58, orange, cx: 205, cy: 264)
            let s = ShiftClock.next().first
            mid(bg, ShiftClock.hours.isEmpty ? "Vardiya saatini yaz" : "Şu an vardiya yok", sys(24, .semibold), 205, 350, white)
            let t = ShiftClock.hours.isEmpty ? "Ayarlar › Widget ve modlar" : s.map { "Sıradaki: " + DayBell.text($0.start, "EEEE HH:mm") } ?? ""
            let f = fit(t, 19, .regular, 320); mid(bg, f.1, f.0, 205, 382, soft)
            return L
        }
        mid(bg, "Çıkışa", sys(32, .semibold), 205, 244, orange)
        // "2 sa 31 dk": iki sayı canlı, birimler çizili
        let f = sys(60, .bold), u = sys(33, .semibold), d = Draw.Digits(f, white), a = Int(Renderer.advance(u, "sa")), b = Int(Renderer.advance(u, "dk")), v = ExitClock.value(n)
        let hw = (v.0 > 9 ? 2 : 1) * d.w, all = hw + 7 + a + 16 + 2 * d.w + 7 + b, x = 205 - all / 2
        let h = d.item(x + hw, 318, LiveText.typeCity, Align.right, v.0), m = d.item(x + hw + 7 + a + 16 + 2 * d.w, 318, LiveText.typeMissed, Align.right, v.1)
        h.tag = ExitClock.tag; m.tag = ExitClock.tag; L.items.append(h); L.items.append(m)
        Renderer.drawText(bg, "sa", u, CGFloat(x + hw + 7), 318, white); Renderer.drawText(bg, "dk", u, CGFloat(x + all - b), 318, white)
        if let e = ShiftClock.active()?.end ?? (ExitClock.test != nil ? now.addingTimeInterval(Double(n) * 60) : nil) { mid(bg, "Bitiş " + DayBell.text(e, "HH:mm"), sys(28, .regular), 205, 370, soft) }
        return L
    }
}
