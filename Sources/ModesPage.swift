import SwiftUI

/// Ayarlar › Widget ve modlar. Yönetici: Ali Kıyak
struct ModesPage: View {
    @ObservedObject var m: Model
    let acc: Color
    @StateObject private var thumbs = ThumbCache()
    @State private var four = Modes.four
    @State private var mute = SleepMode.mute
    @State private var wake = SleepMode.wake
    @State private var hours = ShiftClock.hours
    @State private var onFace = StripAlert.enabled.contains(.vardiya)
    @State private var lock = ShiftClock.lock
    init(m: Model, acc: Color) { self.m = m; self.acc = acc }

    private var faces: [(Int, String)] { Gallery.all.filter { !FaceNumber.hidden($0.template) || four.contains($0.template) }.map { ($0.template, FaceNumber.label($0.template) + $0.name) } }
    private func time(_ get: Int, _ set: @escaping (Int) -> Void) -> Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: get / 60 % 24, minute: get % 60, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d); set((c.hour ?? 0) * 60 + (c.minute ?? 0))
        })
    }
    private struct Box: Identifiable { let id: Int }
    @State private var open: Box?
    /// Aynı satırda dört NavigationLink olunca iOS hepsini birden açıyor ve ok koyuyor: ayrı sayfa açılır
    private func slot(_ i: Int) -> some View {
        Button { open = Box(id: i) } label: {
            VStack(spacing: 6) {
                FaceThumb(cache: thumbs, t: four[i], design: m.d, w: 68)
                Text("Değiştir").font(.system(size: 13, weight: .medium)).foregroundColor(acc)
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private func picker(_ i: Int) -> some View {
        NavigationView {
            FacePick(faces: faces, last: false, design: m.d, cache: thumbs, pick: Binding(get: { four[i] }, set: { v in
                var a = four
                if let k = a.firstIndex(of: v) { a[k] = a[i] }   // başka kutudaysa yer değiştirirler
                a[i] = v; four = a; Modes.four = a
            }))
        }.navigationViewStyle(.stack)
    }
    private func mode(_ icon: String, _ c: Color, _ t: String, _ s: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(c).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) { Text(t); Text(s).font(.subheadline).foregroundColor(.gray) }
        }
    }
    @ViewBuilder private func shift(_ n: String) -> some View {
        if let h = hours[n], h.count == 2 {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(n).font(.system(size: 16, weight: .medium)); Spacer()
                    Button { hours[n] = nil; ShiftClock.hours = hours } label: { Image(systemName: "minus.circle.fill").font(.system(size: 20)).foregroundColor(.gray) }.buttonStyle(.plain).accessibilityLabel("Saatini sil")
                }
                HStack {
                    DatePicker("Giriş", selection: time(h[0]) { v in hours[n] = [v, h[1]]; ShiftClock.hours = hours }, displayedComponents: .hourAndMinute)
                    DatePicker("Çıkış", selection: time(h[1]) { v in hours[n] = [h[0], v]; ShiftClock.hours = hours }, displayedComponents: .hourAndMinute)
                }.font(.subheadline)
            }
        } else {
            HStack { Text(n); Spacer(); Button("Saatini yaz") { hours[n] = [480, 1020]; ShiftClock.hours = hours }.buttonStyle(.bordered).font(.system(size: 14)) }
        }
    }
    var body: some View {
        Form {
            Section {
                HStack(spacing: 8) { ForEach(0..<min(4, four.count), id: \.self) { slot($0) } }.padding(.vertical, 6).sheet(item: $open) { b in picker(b.id) }
            } header: { Text("Kadranlarım widget'ı") } footer: { Text("Widget'ta dokunduğun kadran sormadan saate yüklenir.") }
            Section {
                mode("car.fill", .blue, "Araba", "Park yerini kaydeder")
                mode("briefcase.fill", .orange, "İş", "Vardiya sayacını açar, yeniden basınca kapatır")
                mode("moon.fill", acc, "Uyku", mute ? "Parlaklık 20, bu uygulamanın mesajları susar" : "Parlaklık 20")
                DatePicker("Uyku bitsin", selection: time(wake) { v in wake = v; SleepMode.wake = v }, displayedComponents: .hourAndMinute)
                Toggle("Kadran Atölyesi'nin mesajları gelmesin", isOn: $mute).tint(acc).onChange(of: mute) { SleepMode.mute = $0 }
            } header: { Text("Modlar widget'ı") } footer: { Text("Uyku bitince parlaklık eski hâline döner. Haber, WhatsApp gibi öbür uygulamaların bildirimleri saate telefondan gelir, bu uygulama onları kesemiyor.") }
            Section {
                ForEach(ShiftClock.names, id: \.self) { shift($0) }
            } header: { Text("Vardiya saatleri") } footer: { Text(ShiftSync.days.isEmpty ? "Vardiya Takvimi'nde \"⌚ Saate\" düğmesine basarsan vardiya adların buraya gelir." : "İzin gibi çalışmadığın günlerin saatini boş bırak.") }
            Section {
                Toggle("Saatte kadranda", isOn: $onFace).tint(acc).onChange(of: onFace) { v in
                    StripAlert.enabled = StripAlert.listed.filter { $0 == .vardiya ? v : StripAlert.enabled.contains($0) }
                    m.render(); Modes.sync(); StripAlert.tick()
                }
                Toggle("Kilit ekranında", isOn: $lock).tint(acc).onChange(of: lock) { ShiftClock.lock = $0 }
                if onFace, !LiveText.onFace.slots.contains(StripAlert.vardiya.key) {
                    Text(HideTimer.on ? "Kadranı bir kez saate gönder, sonra yüklemeden çıkar. Gönderdiğin hâlde bu yazı kalıyorsa kadranda yer yoktur: Uyarılar'dan birini kapat." : "Önce Uyarılar sayfasında yüklemesiz sayacı aç.").font(.footnote).foregroundColor(.orange)
                    if HideTimer.on { Button(m.busy ? "Gönderiliyor…" : "Kadranı saate gönder") { m.send() }.disabled(m.busy || m.deviceId == nil) }
                }
            } header: { Text("Vardiya sayacı nerede dursun") } footer: { Text("Saatte kalan saat yazar, kadranda yer varsa son 99 dakikayı tek tek sayar; o sırada semt yerine yalnız ilçe görünür. Kilit ekranı kartı uygulamayı ya da İş düğmesini açınca başlar.") }
            Section { Text("Ana ekranda boş yere basılı tut, Düzenle › Araç Takımı Ekle › Kadran Atölyesi. Kadranlarım, Modlar ve Vardiya sayacı sonda.").font(.subheadline) } header: { Text("Widget nasıl eklenir") }
        }
    }
}

/// Denetim: üç widget'ın görünüşü (-sayfa ayar-widgetlar)
@available(iOS 17.0, *)
struct ModesShot: View {
    @State private var pics: [Int: UIImage] = [:]
    @State private var line = "bekliyor"
    @State private var shelf = FaceShelf()
    private func box<V: View>(_ w: CGFloat, @ViewBuilder _ v: () -> V) -> some View { v().padding(12).frame(width: w, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(.black)) }
    var body: some View {
        let now = Date(), s = [ShiftSpan(name: "Sabah", start: now.addingTimeInterval(-3600), end: now.addingTimeInterval(12000))]
        VStack(spacing: 12) {
            box(338) { ShelfView(s: shelf, pics: pics) }
            box(338) { ModesView(s: { var x = ModeState(); x.parked = now; x.work = true; return x }(), now: now) }
            HStack(spacing: 12) { box(158) { ShiftHomeView(list: s, now: now) }; box(158) { ShiftHomeView(list: [ShiftSpan(name: "Gece", start: now.addingTimeInterval(30000), end: now.addingTimeInterval(60000))], now: now) } }
            ShiftLockView(s: .init(name: "Sabah", start: s[0].start, end: s[0].end), over: false).background(RoundedRectangle(cornerRadius: 22).fill(.black))
            Text(line).font(.footnote)
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.gray)
        .task {
            // resimler gerçek yoldan: kapı açılır, widget'ın okuyuşuyla alınır
            let ids = Modes.four, door = FaceDoor(), d = Model.shared.d
            let made: [Data] = ids.map { t in var x = d; x.template = t; return UIImage(cgImage: Renderer.compose(Renderer.layout(x, photo: nil)).scaled(205, 251).cgImage).jpegData(compressionQuality: 0.85) ?? Data() }
            let port: UInt16 = await withCheckedContinuation { k in door.open(77, made) { k.resume(returning: $0) } }
            var f = FaceShelf(); f.version = 77; f.port = port; f.now = ids.first ?? -1; f.sending = ids.count > 1 ? ids[1] : -1; f.faces = ids.map { ($0, Gallery.name($0) ?? "") }
            TimerLink.shelf.write(f.packed)
            guard let r = TimerLink.shelf.read().flatMap({ FaceShelf(packed: $0) }) else { line = "kanal okunamadı"; return }
            let got = await FaceDoor.fetch(r)
            var bad = r; bad.version = 78
            let wrong = await FaceDoor.fetch(bad)
            for (i, x) in (got ?? []).enumerated() where i < r.faces.count { pics[r.faces[i].id] = UIImage(data: x) }
            shelf = r
            line = "kapı \(port) · \(got?.count ?? -1) resim, \(made.map(\.count).reduce(0, +) / 1024) KB · yanlış sürüm: \(wrong == nil ? "verilmedi" : "HATA")"
        }
    }
}

extension FaceCheck {
    /// (-yeni3) vardiya hesabı ve saatteki yazısı
    static func modes(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard, cal = Calendar.current, d0 = cal.startOfDay(for: Date())
        func at(_ h: Double) -> Date { d0.addingTimeInterval(h * 3600) }
        var g: [String: String] = [:]
        for (k, n) in ["Gece", "Sabah", "İzin", "Gece"].enumerated() { g[ShiftSync.dayKey(cal.date(byAdding: .day, value: k - 1, to: d0)!)] = n }
        ud.set(try? JSONSerialization.data(withJSONObject: ["g": g]), forKey: ShiftSync.key)
        ud.set(["Sabah": [480, 1020], "Gece": [1380, 420]], forKey: "shiftHours")
        for h in [3.0, 7.5, 12.0, 16.0, 16.9, 20.0] {
            let n = ShiftClock.next(at(h)), a = ShiftClock.active(at(h))
            lines.append("MOD|vardiya|\(h)|\(a.map { "\($0.name) " + ShiftSpan.left($0.end, at(h)) } ?? "yok")|sırada \(n.count)|saatte=\(StripAlert.vardiya.value(at(h)) as Any) dk=\(StripAlert.vardk.value(at(h)) as Any)")
        }
        let p = ShiftSpan.pack(ShiftClock.next(at(12)))
        lines.append("MOD|paket|\(p.utf8.count) bayt|\(ShiftSpan.unpack(p).count)")
        var f = FaceShelf(); f.version = .max; f.port = 65535; f.now = 532; f.sending = 531
        f.faces = [(529, "Fotoğraf arkası saat"), (532, "Siyahta kendi resmim"), (531, "Hazırlık puanı"), (430, "Şğüçöı ŞĞÜÇÖİ şğüç")]
        lines.append("MOD|raf|\(f.packed.utf8.count) bayt|\(FaceShelf(packed: f.packed)?.faces.map(\.name) ?? [])")
        let keep = StripAlert.enabled, was = HideTimer.on
        HideTimer.on = true; StripAlert.enabled = [.pil, .cevapsiz, .yagmur, .vardiya]
        for (i, n) in [PeakFace.name, MarkFace.name, "Orman"].enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == n })?.template else { continue }
            var d = Design(); d.template = t; HideTimer.slim = 0; HideTimer.drawing = t
            lines.append("MOD|uyarı|\(n)|\(HideTimer.alerts.map(\.key))")
            _ = Renderer.buildFile(d, photo: nil)
            lines.append("MOD|sığan|\(n)|slim=\(HideTimer.slim)|\(HideTimer.alerts.map(\.key))")
            for (k, a) in HideTimer.alerts.enumerated() where a == .vardiya || a == .vardk {
                HideTimer.show = HideTimer.cityMax + k; WayFinder.sample = a == .vardiya ? 3 : 85
                if let png = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-mod-\(i)-\(a.rawValue).png")) }
            }
            HideTimer.show = nil; WayFinder.sample = nil; HideTimer.drawing = nil
        }
        StripAlert.enabled = keep; HideTimer.on = was
        ud.removeObject(forKey: ShiftSync.key); ud.removeObject(forKey: "shiftHours")
    }
}
