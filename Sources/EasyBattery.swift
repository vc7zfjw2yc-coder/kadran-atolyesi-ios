import SwiftUI

/// Ayarlar › Pil dostu: pili yiyen ayarlar ve yanlarında düğmesi. Düğmeye basılmadan hiçbir ayar değişmez,
/// basılan her değişiklik "Geri al" ile eski değerine döner. Yönetici: Ali Kıyak
enum EasyBattery {
    struct Change: Codable, Equatable, Identifiable { var id: String, name: String, old: Int, new: Int }
    private static var ud: UserDefaults { .standard }
    static var changes: [Change] {
        get { ud.data(forKey: "pilDostu").flatMap { try? JSONDecoder().decode([Change].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "pilDostu") }
    }
    struct Row: Identifiable {
        let id: String, icon: String, color: Color, name: String, now: Int, target: Int?
        var note: String { EasyBattery.word(id, now) }
        var button: String { target.map { id == "sky" ? "Azalt" : ["stress", "oxygen", "aod"].contains(id) ? "Kapat" : EasyBattery.short(id, $0) + " yap" } ?? "" }
    }
    static func short(_ id: String, _ v: Int) -> String {
        switch id {
        case "every": return v == 0 ? "Kapalı" : "\(v) dk"
        case "sec": return "\(v) sn"
        case "stress", "oxygen", "aod", "sky": return v == 1 ? "Açık" : "Kapalı"
        default: return "%\(v)"
        }
    }
    static func word(_ id: String, _ v: Int) -> String {
        switch id {
        case "every": return v == 0 ? "Kapalı" : "\(v) dakikada bir"
        case "sec": return "\(v) saniye açık kalıyor"
        case "sky": return "Son 24 saatte \(loads) yükleme"
        default: return short(id, v)
        }
    }
    static var loads: Int { let t = Date().addingTimeInterval(-86400); return WatchWork.all().filter { $0.k == .face && $0.t > t }.count }

    static func rows(_ v: WatchPrefs.Values, aod: Bool) -> [Row] {
        var a: [Row] = []
        let sun = Color(red: 1, green: 0.62, blue: 0.04), red = Color(red: 0.96, green: 0.26, blue: 0.35), violet = Color(red: 0.49, green: 0.4, blue: 1)
        func add(_ id: String, _ icon: String, _ c: Color, _ n: String, _ now: Int, _ good: Int, less: Bool = true) { a.append(Row(id: id, icon: icon, color: c, name: n, now: now, target: (less ? now > good : now > 0 && now < good) ? good : nil)) }
        if WatchLight.on {
            let best = [80, 40, 20]
            for i in 0..<3 { add(WatchLight.keys[i], "sun.max.fill", sun, WatchLight.names[i] + " parlaklığı", WatchLight.level(i), best[i]) }
        } else { add("light", "sun.max.fill", sun, "Parlaklık", v.light, 60) }
        add("aod", "sun.min.fill", Color(red: 0.35, green: 0.34, blue: 0.84), "Daima açık ekran", aod ? 1 : 0, 0)
        add("sec", "timer", Color(red: 0.1, green: 0.55, blue: 0.96), "Ekran süresi", v.seconds, 10)
        add("every", "heart.fill", red, "Nabız ölçümü", v.every, 30, less: false)
        add("oxygen", "lungs.fill", red, "Otomatik SpO2", v.oxygen ? 1 : 0, 0)
        add("stress", "waveform.path.ecg", red, "Otomatik stres", v.stress ? 1 : 0, 0)
        // yükleme: yalnız kendiliğinden yenilenen kadranlarda azaltılabilir
        let auto = SkyAuto.enabled && SkyAuto.covers(Gallery.name(Model.shared.d.template)) && loads >= 5
        a.append(Row(id: "sky", icon: "arrow.clockwise", color: violet, name: "Kadran yüklemesi", now: SkyAuto.enabled ? 1 : 0, target: auto ? 0 : nil))
        return a
    }
    /// Şimdi hâlâ bizim yazdığımız değerde duranlar: elle sonradan değiştirilen listeden düşer
    static func live(_ rows: [Row]) -> [Change] { changes.filter { c in rows.first { $0.id == c.id }?.now == c.new } }

    static func write(_ id: String, _ n: Int, _ p: WatchPrefs, _ done: @escaping (Bool) -> Void) {
        switch id {
        case "lightDay", "lightEve", "lightNight": ud.set(n, forKey: id); WatchLight.tick(); done(true)
        case "light": p.set({ $0.light = n }, 0x07, [UInt8(max(20, min(100, n)))], done)
        case "sec": p.set({ $0.seconds = n }, 0x25, [UInt8(n & 0xff), UInt8(n >> 8)], done)
        case "every": p.set({ $0.every = n }, 0x5c, [UInt8(n)], done)
        case "stress": p.set({ $0.stress = n == 1 }, 0x90, [1, WatchPrefs.stressKey, UInt8(n)], done)
        case "oxygen": p.set({ $0.oxygen = n == 1 }, 0x90, [1, WatchPrefs.oxygenKey, UInt8(n)], done)
        case "aod":
            if Model.shared.busy || Model.shared.up.busy { p.note = "Saat meşgul, biraz sonra yeniden dene."; done(false) } else { Model.shared.setAOD(n == 1); done(true) }
        case "sky": SkyAuto.enabled = n == 1; done(true)
        default: done(false)
        }
    }
}

struct EasyBatteryPage: View {
    @ObservedObject var m: Model
    let acc: Color
    @StateObject private var p = WatchPrefs()
    @State private var rev = 0
    init(m: Model, acc: Color) { self.m = m; self.acc = acc }

    private func go(_ r: EasyBattery.Row, _ n: Int) {
        EasyBattery.write(r.id, n, p) { ok in
            guard ok else { return }
            var a = EasyBattery.changes
            let old = a.first { $0.id == r.id && $0.new == r.now }?.old ?? r.now
            a.removeAll { $0.id == r.id }
            a.append(.init(id: r.id, name: r.name, old: old, new: n))
            EasyBattery.changes = a; rev += 1
        }
    }
    private func back(_ c: EasyBattery.Change) {
        EasyBattery.write(c.id, c.old, p) { ok in if ok { EasyBattery.changes.removeAll { $0.id == c.id }; rev += 1 } }
    }
    private func pill(_ t: String, _ f: @escaping () -> Void) -> some View {
        Button(t, action: f).font(.system(size: 14.5, weight: .semibold)).foregroundColor(acc)
            .padding(.horizontal, 13).frame(height: 34).background(Capsule().fill(acc.opacity(0.16))).buttonStyle(.plain)
    }
    private func line(_ r: EasyBattery.Row) -> some View {
        HStack {
            SetRow(icon: r.icon, color: r.color, title: r.name, note: r.note)
            Spacer(minLength: 6)
            if let n = r.target { pill(r.button) { go(r, n) } } else { Text("İyi").font(.system(size: 15, weight: .semibold)).foregroundColor(.green) }
        }
    }
    private var wait: Bool { p.note.hasSuffix("…") || m.busy }
    var body: some View {
        let rows = EasyBattery.rows(p.v, aod: m.aod), done = EasyBattery.live(rows)
        Form {
            Section {} footer: { Text("Düğmesine basmadığın hiçbir ayar değişmez.") }
            if WatchSaver.active || SleepMode.holds {
                Section { Text(WatchSaver.active ? "Saat şu an pil tasarrufunda. Pil dolunca buradan bakabilirsin." : "Uyku açık. Bitince buradan bakabilirsin.").foregroundColor(.gray) }
            } else if p.known {
                Section { ForEach(rows.filter { $0.target != nil } + rows.filter { $0.target == nil }) { line($0) } } header: { Text("Pili en çok yiyenler") } footer: {
                    Text("Kadran yüklemesinde \"Azalt\", gökyüzü ve tahmin için kendiliğinden yüklemeyi kapatır. Uygulamayı açınca yine yenilenir.")
                }.disabled(wait)
                if !done.isEmpty {
                    Section("Değiştirdiklerin") {
                        ForEach(done) { c in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) { Text(c.name); Text("\(EasyBattery.short(c.id, c.old)) yerine \(EasyBattery.short(c.id, c.new))").font(.footnote).foregroundColor(.gray) }
                                Spacer(minLength: 6)
                                pill("Geri al") { back(c) }
                            }
                        }
                    }.disabled(wait)
                }
            } else {
                Section { Button("Saatten yeniden oku") { p.read() }.disabled(wait) }
            }
            if !p.note.isEmpty { Section {} footer: { Text(p.note) } }
        }
        .id(rev)
        .onAppear {
            if CommandLine.arguments.contains("-sayfa") {
                p.known = true; p.v.every = 10; p.v.seconds = 5
                EasyBattery.changes = [.init(id: "stress", name: "Otomatik stres", old: 1, new: 0)]; p.v.stress = false
            } else if !p.known { p.read() }
        }
    }
}

/// Galeride gizlenen kadranlar: silinmez, "Gizlenenler"den geri gelir. Favoriler ve arama etkilenmez.
enum FaceHide {
    static var list: [Int] {
        get { UserDefaults.standard.array(forKey: "gizliKadran") as? [Int] ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "gizliKadran") }
    }
    static func has(_ t: Int) -> Bool { list.contains(t) }
    // MARK: silinenler: hiçbir listede ve aramada çıkmaz, numaralar kaymaz. Süresi dolana kadar Ayarlar › Görünüm'den geri gelir
    private(set) static var gone: Set<Int> = Set(UserDefaults.standard.array(forKey: "silinenKadran") as? [Int] ?? [])
    private static func keep(_ s: Set<Int>) { gone = s; UserDefaults.standard.set(s.sorted(), forKey: "silinenKadran") }
    /// Seçili kadran silinmez
    static func erase() {
        let now = Model.shared.d.template, a = list.filter { $0 != now }
        keep(gone.union(a)); list = list.filter { $0 == now }; sweep()
        let ud = UserDefaults.standard
        ud.set((ud.array(forKey: "favs") as? [Int] ?? []).filter { !gone.contains($0) }, forKey: "favs")
    }
    static func bringBack() { let a = trash; keep(gone.subtracting(a)); dates = [:]; list += a.filter { !list.contains($0) } }

    // MARK: çöp kutusu: silinenler seçilen süre bekler, sonra geri getirilemez (numaralar yine kaymaz)
    private static var dead: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: "bitenKadran") as? [Int] ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: "bitenKadran") }
    }
    /// Kadran numarası: silindiği an
    private static var dates: [String: Double] {
        get { UserDefaults.standard.dictionary(forKey: "silinmeAni") as? [String: Double] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "silinmeAni") }
    }
    /// Geri getirilebilenler
    static var trash: [Int] { gone.subtracting(dead).sorted() }
    /// Silinenler sayfasındaki sıra; uygulamadan kaldırılmış kadranlar görünmez
    static var trashFaces: [Gallery.T] {
        let t = Set(trash)
        return Gallery.all.filter { t.contains($0.template) && !FaceNumber.removed.contains($0.template) }
    }
    /// Seçilenler doğrudan galerideki yerine döner
    static func restore(_ some: Set<Int>) {
        let a = some.intersection(trash)
        keep(gone.subtracting(a))
        var m = dates
        for t in a { m["\(t)"] = nil }
        dates = m
        list.removeAll { a.contains($0) }
    }
    static let periods: [(days: Int, name: String)] = [(7, "1 hafta"), (14, "2 hafta"), (30, "1 ay"), (90, "3 ay"), (0, "Hiç silinmesin")]
    /// Kaç gün sonra tamamen silinsin; 0: hiç
    static var days: Int {
        get { UserDefaults.standard.object(forKey: "copGun") as? Int ?? 7 }
        set {
            UserDefaults.standard.set(newValue, forKey: "copGun")
            guard newValue > 0 else { return }
            // süre kısaltılınca bekleyenler o anda silinmesin: en az bir gün kalır
            let first = Date().timeIntervalSince1970 - Double(newValue - 1) * 86400
            dates = dates.mapValues { max($0, first) }
        }
    }
    /// Süresi dolanları ayırır; yeni silinenlerin süresini başlatır
    static func sweep(_ now: Date = Date()) {
        let t = now.timeIntervalSince1970
        var m = dates, done = dead, moved = false
        for k in trash {
            guard let at = m["\(k)"] else { m["\(k)"] = t; moved = true; continue }
            if days > 0, t - at >= Double(days) * 86400 { done.insert(k); m["\(k)"] = nil; moved = true }
        }
        if moved { dates = m; dead = done }
    }
    /// İlk silinecek olana kalan gün
    static func nextDays(_ now: Date = Date()) -> Int? {
        guard days > 0, let first = trash.compactMap({ dates["\($0)"] }).min() else { return nil }
        return max(0, Int(ceil((first + Double(days) * 86400 - now.timeIntervalSince1970) / 86400)))
    }
    static func toggle(_ t: Int) { if let i = list.firstIndex(of: t) { list.remove(at: i) } else { list.append(t) } }
    static var faces: [Gallery.T] { list.reversed().compactMap { t in Gallery.all.first { $0.template == t && !FaceNumber.hidden(t) } } }
}

/// Bütün illerin resmi, adı ve yeri. Resimler sırayla iner, telefonda kalır.
struct CityListPage: View {
    @State private var pics: [String: UIImage] = [:]
    @State private var bad: Set<String> = []
    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    static let names: [String] = [CityPic.home] + CityPic.pages.keys.sorted { $0.compare($1, locale: Locale(identifier: "tr_TR")) == .orderedAscending }
    private static let q = DispatchQueue(label: "kadran.iller", qos: .userInitiated)

    private static func small(_ b: Bitmap) -> UIImage { UIImage(cgImage: b.scaled(205, 251).cgImage) }
    private func load(_ il: String) {
        guard pics[il] == nil, !bad.contains(il) else { return }
        CityListPage.q.async {
            if il == CityPic.home {
                guard let u = Bundle.main.url(forResource: "sehir_anit", withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path) else { return }
                DispatchQueue.main.async { pics[il] = im }
                return
            }
            var ok = FileManager.default.fileExists(atPath: CityPic.url(il).path)
            if !ok {
                let w = DispatchSemaphore(value: 0)
                CityPic.fetch(il) { ok = $0; w.signal() }
                _ = w.wait(timeout: .now() + 45)
            }
            let im = ok ? UIImage(contentsOfFile: CityPic.url(il).path)?.cgImage : nil
            let ui = im.map { CityListPage.small(CityPic.compose($0)) }
            DispatchQueue.main.async { if let u = ui { pics[il] = u } else { bad.insert(il) } }
        }
    }
    var body: some View {
        ScrollView {
            Text("Bu ile gidince kadranın arkasına bu resim gelir.").font(.footnote).foregroundColor(.gray).padding(.top, 8)
            LazyVGrid(columns: cols, spacing: 18) {
                ForEach(CityListPage.names, id: \.self) { il in
                    VStack(spacing: 5) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(Color.tone(0.12))
                            if let u = pics[il] { Image(uiImage: u).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 24)) }
                            else if bad.contains(il) { Text("İnternet yok ya da resim gelmedi").font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center).padding(10) }
                            else { ProgressView() }
                        }.aspectRatio(410.0 / 502.0, contentMode: .fit)
                        Text(il).font(.system(size: 16, weight: .semibold))
                        Text(CityPic.spot(il)).font(.system(size: 13.5)).foregroundColor(.gray).lineLimit(1).minimumScaleFactor(0.8)
                    }.onAppear { load(il) }
                }
            }.padding(.horizontal, 18).padding(.vertical, 12)
            Text("Ankara'da kadranın kendi resmi kalır. Öbür resimler Vikipedi'den.").font(.footnote).foregroundColor(.gray).padding(.bottom, 24)
        }
        .navigationTitle("Şehir resimleri").navigationBarTitleDisplayMode(.inline)
    }
}
