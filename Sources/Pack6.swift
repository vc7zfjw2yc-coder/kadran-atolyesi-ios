import CoreLocation
import MapKit
import SwiftUI
import UIKit

// Altıncı paket (31.12.2026): Eve varış, Günün sözü, İş programı kadranları ve sayfaları; Özel gün süsü Festive.swift'te. Yönetici: Ali Kıyak

extension PackFace {
    // MARK: 7 · Eve varış
    static func homeFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(6, 52, 60), Draw.rgb(4, 22, 30), Draw.rgb(12, 84, 88)], [0, 0.6, 1]), soft = Draw.rgb(176, 222, 224), c = bg.ctx
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        guard let t = HomeWay.trip else {
            Gallery.symAny(bg, ["house.fill"], 78, UIColor(white: 1, alpha: 0.9), cx: 205, cy: 282)
            mid(bg, HomeWay.home == nil ? "Ev yerini seç" : "Yolda değilsin", sys(24, .semibold), 205, 376, white)
            mid(bg, HomeWay.home == nil ? "Uygulamada: Araçlar › Eve varış" : "Yola çıkınca widget'a bas", sys(17, .regular), 205, 404, soft)
            return L
        }
        // araba, kesik çizgi, ev
        c.setStrokeColor(UIColor(white: 1, alpha: 0.45).cgColor); c.setLineWidth(4); c.setLineCap(.round); c.setLineDash(phase: 0, lengths: [1, 13])
        c.move(to: CGPoint(x: 112, y: 222)); c.addLine(to: CGPoint(x: 300, y: 222)); c.strokePath(); c.setLineDash(phase: 0, lengths: [])
        Gallery.symAny(bg, ["car.side.fill", "car.fill"], 32, white, cx: 76, cy: 220)
        Gallery.symAny(bg, ["house.fill"], 30, Draw.rgb(110, 231, 200), cx: 336, cy: 220)
        // kalan dakika ve varış saati canlı: kadran yeniden yüklenmez
        let f = sys(78, .bold), u = sys(32, .semibold), n = Draw.Digits(f, white), v = HomeWay.value, a = Int(Renderer.advance(u, "dk")), x = 205 - (2 * n.w + 10 + a) / 2
        let m = n.item(x + 2 * n.w, 330, LiveText.typeMissed, Align.right, v.1); m.tag = HomeWay.tag; L.items.append(m)
        Renderer.drawText(bg, "dk", u, CGFloat(x + 2 * n.w + 10), 330, soft)
        let w = Draw.words((0..<10).map { DayBell.text(t.base.addingTimeInterval(Double($0) * HomeWay.step), "HH:mm") + " gibi evdesin" }, sys(25, .semibold), white, align: 0)
        let s = Renderer.Item(6, w.imgs, 205 - w.w / 2, 380 - w.up, type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: v.0); s.tag = HomeWay.tag; L.items.append(s)
        mid(bg, (t.road < 0 ? "" : ["Yol açık", "Trafik biraz yoğun", "Trafik yoğun"][min(2, t.road)] + " · ") + "\(t.km) km", sys(19, .medium), 205, 420, t.road == 2 ? Draw.rgb(255, 176, 120) : soft)
        return L
    }

    // MARK: 8 · Günün sözü
    static func sayingFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(52, 36, 24), Draw.rgb(18, 13, 10), Draw.rgb(74, 48, 28)], [0, 0.6, 1]), soft = Draw.rgb(226, 200, 170), t = Saying.today(testNow ?? Date())
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        box(bg, CGRect(x: 32, y: 194, width: 346, height: 218), 28, UIColor(white: 1, alpha: 0.1))
        Renderer.drawText(bg, "\u{201C}", sys(58, .bold), 54, 246, Draw.rgb(255, 196, 120))
        // sığan en büyük yazı, en çok 6 satır
        var z: CGFloat = 32, rows: [String] = []
        while true { rows = wrap(t.text, sys(z, .semibold), 300); if rows.count <= 6, CGFloat(rows.count) * z * 1.2 <= 132 || z <= 17 { break }; z -= 1; if z < 14 { break } }
        let h = CGFloat(rows.count) * z * 1.2, y0 = 306 - h / 2
        for (i, r) in rows.enumerated() { mid(bg, r, sys(z, .semibold), 205, y0 + z * 0.95 + CGFloat(i) * z * 1.2, white) }
        mid(bg, t.mine ? "Senin sözün" : "Atasözü", sys(16, .regular), 205, 398, soft)
        return L
    }

    // MARK: 9 · İş programı
    static func jobsFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(24, 20, 52), Draw.rgb(10, 10, 18), Draw.rgb(34, 28, 78)], [0, 0.6, 1]), soft = Draw.rgb(190, 184, 228), n = WorkPlan.next(now), a = Array((n?.items ?? []).prefix(3))
        var L = Renderer.Layout(bg: bg)
        clock(&L, 88, 118)
        date(&L, 20, .regular, 164, soft)
        guard let n = n else {
            Gallery.symAny(bg, ["checkmark.circle.fill"], 62, soft, cx: 205, cy: 270)
            mid(bg, WorkPlan.list.isEmpty && !WorkPlan.calendar ? "İşlerini ekle" : "Bu hafta iş yok", sys(22, .semibold), 205, 350, white)
            return L
        }
        mid(bg, WorkPlan.title(n.off, n.items[0].at) + (n.items.count > 3 ? " · \(n.items.count) iş" : ""), sys(18, .semibold), 205, 200, soft)
        for (i, j) in a.enumerated() {
            let y = 214 + CGFloat(i) * 72
            box(bg, CGRect(x: 34, y: y, width: 342, height: 62), 20, i == 0 ? Draw.rgb(108, 82, 232) : UIColor(white: 1, alpha: 0.11))
            Renderer.drawText(bg, DayBell.text(j.at, "HH:mm"), sys(24, .bold), 54, y + 40, i == 0 ? white : soft)
            let f = fit(j.name, 22, .semibold, 220, least: 17); Renderer.drawText(bg, f.1, f.0, 138, y + 39, white)
        }
        return L
    }
}

// MARK: - Sayfalar
/// Yer seçme: şu an burada, adres ya da kayıtlı yer
struct SpotRows: View {
    let title: String
    @Binding var spot: HomeWay.Spot?
    @State private var search = ""
    @State private var found: [MKMapItem] = []
    @State private var working = false
    @State private var msg = ""
    @State private var open = false
    init(title: String, spot: Binding<HomeWay.Spot?>) { self.title = title; _spot = spot }
    private func set(_ n: String, _ c: CLLocationCoordinate2D) { spot = .init(name: String(n.prefix(40)), lat: c.latitude, lon: c.longitude); found = []; search = ""; msg = ""; open = false }
    private func look() {
        let q = MKLocalSearch.Request(); q.naturalLanguageQuery = search; working = true
        if let la = UserDefaults.standard.object(forKey: "lat") as? Double, let lo = UserDefaults.standard.object(forKey: "lon") as? Double { q.region = MKCoordinateRegion(center: .init(latitude: la, longitude: lo), latitudinalMeters: 60000, longitudinalMeters: 60000) }
        MKLocalSearch(request: q).start { r, _ in working = false; found = Array((r?.mapItems ?? []).prefix(6)); msg = found.isEmpty ? "Bulunamadı, ilçe adını da yaz." : "" }
    }
    var body: some View {
        HStack { Text(title); Spacer(); Text(spot?.name ?? "Seçilmedi").foregroundColor(.gray).lineLimit(1); Button(open ? "Kapat" : spot == nil ? "Seç" : "Değiştir") { open.toggle() }.buttonStyle(.borderless).tint(ContentView.violet) }
        if open {
            Button(working ? "Aranıyor…" : "Şu an buradayım") {
                working = true
                Task { let l = await SpotFinder.shared.find(); working = false; if let l = l { set("Kayıtlı yer", l.coordinate) } else { msg = "Konum alınamadı, açık bir yerde yeniden dene." } }
            }.disabled(working).tint(ContentView.violet)
            HStack { TextField("ya da adresini yaz", text: $search).onSubmit { if !search.isEmpty { look() } }; Button("Ara") { look() }.buttonStyle(.borderless).disabled(search.isEmpty || working) }
            ForEach(found, id: \.self) { i in Button { set(i.name ?? search, i.placemark.coordinate) } label: { VStack(alignment: .leading) { Text(i.name ?? ""); Text(i.placemark.title ?? "").font(.footnote).foregroundColor(.gray) } }.buttonStyle(.plain) }
            ForEach(WayFinder.places) { p in Button(p.name) { set(p.name, .init(latitude: p.lat, longitude: p.lon)) }.tint(ContentView.violet) }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
        }
    }
}

struct HomeWayPage: View {
    @ObservedObject private var w = HomeWay.shared
    @State private var home = HomeWay.home
    @State private var work = HomeWay.work
    @State private var auto = HomeWay.auto
    @State private var back = HomeWay.back
    @State private var rev = 0
    init() {}
    var body: some View {
        Form {
            Section {
                SpotRows(title: "Ev", spot: Binding(get: { home }, set: { home = $0; HomeWay.home = $0 }))
                if home != nil {
                    if let t = HomeWay.trip, rev >= 0 {
                        HStack { Text("Yoldasın"); Spacer(); Text("\(HomeWay.left(t)) dakika · \(DayBell.text(HomeWay.round5(t.arrive), "HH:mm")) gibi").foregroundColor(.gray) }
                        Button("Durdur") { w.end("durduruldu"); rev += 1 }.tint(.red)
                    } else { Button(w.busy ? "Yol hesaplanıyor…" : "Eve gidiyorum") { w.go(auto: false) }.disabled(w.busy).tint(ContentView.violet) }
                    if !w.note.isEmpty { Text(w.note).font(.footnote).foregroundColor(.orange) }
                }
            } footer: { Text("Ana ekrana \"Eve varış\" widget'ını eklersen oradan da başlatırsın. Kadran bir kez yüklenir, dakikalar yolda yüklemesiz azalır.") }
            Section {
                Toggle("Eve varınca eski kadrana dön", isOn: Binding(get: { back }, set: { back = $0; HomeWay.back = $0 })).tint(ContentView.violet)
            }
            Section {
                Toggle("İş yerinden çıkınca kendiliğinden", isOn: Binding(get: { auto }, set: { auto = $0; HomeWay.auto = $0 })).tint(ContentView.violet)
                if auto { SpotRows(title: "İş yeri", spot: Binding(get: { work }, set: { work = $0; HomeWay.work = $0 })) }
            } footer: { Text("İşte en az 6 saat kaldıysan başlar, öğle arasında başlamaz." + (auto && !HomeWay.allowed ? " Konum izni \"Her Zaman\" olmalı: iPhone Ayarları › Kadran Atölyesi › Konum." : "")) }
        }
        .onReceive(Timer.publish(every: 20, on: .main, in: .common).autoconnect()) { _ in rev += 1 }
    }
}

struct SayingPage: View {
    @State private var own = Saying.own
    @State private var only = Saying.onlyOwn
    @State private var text = ""
    @State private var rev = 0
    init() {}
    var body: some View {
        let t = Saying.today()
        Form {
            Section {
                Text(t.text).font(.title3.weight(.semibold)).id(rev)
                Button("Başka göster") { Saying.skip += 1; rev += 1 }.tint(ContentView.violet)
            } header: { Text("Bugünün sözü") } footer: { Text("Her sabah yeni bir söz gelir, kadran bir kez yüklenir. İçinde \(Saying.list.count) atasözü var.") }
            Section {
                TextField("Kendi sözünü yaz", text: Binding(get: { text }, set: { text = String($0.prefix(Saying.longest)) }), axis: .vertical).lineLimit(1...4)
                Button("Ekle") { let c = Saying.clean(text); if !c.isEmpty { own.insert(c, at: 0); Saying.own = own; text = ""; rev += 1 } }.tint(ContentView.violet).disabled(Saying.clean(text).isEmpty || own.count >= Saying.most)
                ForEach(own, id: \.self) { Text($0) }.onDelete { own.remove(atOffsets: $0); Saying.own = own; if own.isEmpty { only = false; Saying.onlyOwn = false }; rev += 1 }
                if !own.isEmpty { Toggle("Yalnız benim sözlerim", isOn: Binding(get: { only }, set: { only = $0; Saying.onlyOwn = $0; rev += 1 })).tint(ContentView.violet) }
            } header: { Text("Senin sözlerin") } footer: { Text(own.isEmpty ? "Eklersen üç günde bir seninkilerden gelir." : "Silmek için sola kaydır.") }
        }
    }
}

/// Denetim görüntüleri: ayar-p6-<sayfa>
struct Pack6Shot: View {
    let name: String
    init(name: String) { self.name = name; FaceCheck.sample6() }
    var body: some View {
        switch name {
        case "ayar-p6ev": HomeWayPage()
        case "ayar-p6soz": SayingPage()
        case "ayar-p6is": WorkPlanPage()
        case "ayar-p6widget":
            if #available(iOS 17.0, *) {
                HStack { ForEach(0..<2, id: \.self) { i in HomeHomeView(s: { var s = HomeCardState(); s.ready = true; if i == 1 { s.on = true; s.at = Date().addingTimeInterval(1500) }; return s }()).padding(16).frame(width: 165, height: 165).background(Color(red: 0.03, green: 0.26, blue: 0.3)).clipShape(RoundedRectangle(cornerRadius: 24)) } }
            }
        default: FestivePage(m: Model.shared)
        }
    }
}

extension FaceCheck {
    static func sample6() {
        let c = Calendar.current, w = c.component(.weekday, from: Date())
        HomeWay.home = .init(name: "Mamak", lat: 39.93, lon: 32.92); HomeWay.work = .init(name: "Ostim", lat: 39.97, lon: 32.74)
        Saying.own = ["Az konuş, çok çalış."]
        WorkPlan.list = [.init(name: "Toplantı", minute: 23 * 60 + 50, days: [w]), .init(name: "Çok uzun adlı aylık değerlendirme toplantısı", minute: 23 * 60 + 55, days: [w]), .init(name: "Spor", minute: 23 * 60 + 57, days: [2, 4, 6, w]), .init(name: "Aile yemeği", minute: 23 * 60 + 58, days: [w])]
    }
    static func pack6(_ lines: inout [String], _ dir: URL, _ one: (String, String, UIImage?, Look1) -> Void) {
        let c = Calendar.current
        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ n: Int = 0) -> Date { c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: n))! }
        HomeWay.trip = nil; HomeWay.home = nil; Saying.own = []; Saying.skip = 0; WorkPlan.list = []
        for n in [PackFace.home, PackFace.saying, PackFace.jobs] { one(n, "bos", nil, Look1()) }
        sample6()
        one(PackFace.home, "ev", nil, Look1())
        let t = at(2026, 12, 31, 17, 20); HomeWay.testNow = t; PackFace.testNow = t
        func trip(_ min: Double, _ road: Int) -> HomeWay.Trip { let a = t.addingTimeInterval(min * 60); return .init(start: t, arrive: a, base: HomeWay.round5(a).addingTimeInterval(-600), km: 18, road: road, back: nil, auto: false) }
        HomeWay.trip = trip(24, 2); one(PackFace.home, "yol", nil, Look1())
        lines.append("EV|değer \(HomeWay.value)|\(DayBell.text(HomeWay.round5(HomeWay.trip!.arrive), "HH:mm"))|canlı=\(LiveText.state(PackFace.homeFace()).home)")
        HomeWay.trip!.arrive = t.addingTimeInterval(7 * 60); lines.append("EV|kısaldı yuva \(HomeWay.slot(HomeWay.trip!)) (eksi olmalı)|dk \(HomeWay.value.1)")
        HomeWay.trip = trip(5, 0); one(PackFace.home, "az", nil, Look1(font: 6)); HomeWay.trip = trip(130, 1); one(PackFace.home, "cok", nil, Look1(bg: 2))
        HomeWay.trip = nil; HomeWay.testNow = nil
        WorkPlan.list = [.init(name: "Toplantı", minute: 1050, days: [5]), .init(name: "Çok uzun adlı aylık değerlendirme toplantısı", minute: 1110, days: [5]), .init(name: "Aile yemeği", minute: 1200, days: [], once: t), .init(name: "Spor", minute: 540, days: [6])]
        one(PackFace.jobs, "is", nil, Look1())
        for (d, h) in [(31, 12), (31, 18), (31, 21)] { let n = WorkPlan.next(at(2026, 12, d, h)); lines.append("İŞ|\(d) Ara \(h):00|gün +\(n?.off ?? -1)|" + (n?.items.map { DayBell.text($0.at, "d MMM HH:mm ") + $0.name }.joined(separator: ", ") ?? "yok")) }
        PackFace.testNow = at(2026, 12, 31, 21); one(PackFace.jobs, "yarin", nil, Look1(font: 7)); PackFace.testNow = nil
        // en uzun atasözü ve en uzun kendi sözü
        let long = Saying.list.indices.max { Saying.list[$0].count < Saying.list[$1].count }!
        for k in 0..<Saying.list.count { Saying.skip = k; if Saying.today().text == Saying.list[long] { break } }
        Saying.own = []; one(PackFace.saying, "uzun", nil, Look1())
        Saying.own = ["Kendi yazdığım çok uzun bir söz burada duruyor, yüz on harfe kadar yazılabiliyor ve kadranda taşmadan görünmeli."]; Saying.onlyOwn = true; one(PackFace.saying, "benim", nil, Look1())
        Saying.onlyOwn = false; Saying.own = []; Saying.skip = 0
        var seen = Set<String>(); for k in 0..<Saying.list.count { seen.insert(Saying.today(Date().addingTimeInterval(Double(k) * 86400)).text) }
        lines.append("SÖZ|liste \(Saying.list.count)|art arda farklı \(seen.count)")
        // süs günleri
        SpecialDays.list = [.init(name: "Örnek", day: 5, month: 2, kind: 0)]
        for d in [at(2026, 12, 30, 12), at(2026, 12, 31, 12), at(2027, 1, 1, 9), at(2027, 1, 2, 9), at(2027, 2, 5, 9), at(2027, 3, 8, 9), at(2027, 3, 9, 9), at(2027, 3, 11, 9), at(2027, 3, 12, 9), at(2027, 4, 23, 9), at(2027, 5, 16, 9), at(2027, 5, 19, 9), at(2027, 5, 20, 9), at(2027, 10, 29, 9)] {
            lines.append("SÜS|\(DayBell.text(d, "d MMM yyyy"))|\(Festive.day(d, all: true).map { "\(Festive.kinds[$0.kind].key) \($0.word)" } ?? "yok")")
        }
        let W = 205, H = 251
        for k in Festive.kinds.indices {
            let names = ["Modüler kutular", "Klasik analog", "Büyük tarih", "Fotoğraf saati", CityFace.night, PackFace.days, "Tek kart hava", "Pil halkası", MoonFace.name, "Kronograf"], sheet = Bitmap(W * 5, H * 2)
            for (i, n) in names.enumerated() {
                guard let g = Gallery.all.first(where: { $0.name == n })?.template else { lines.append("SÜS|yok \(n)"); continue }
                autoreleasepool {
                    var d = Design(); d.template = g
                    let was = k == 0 ? Renderer.buildFile(d, photo: nil).count : 0
                    Festive.force = k
                    let L = Renderer.layout(d, photo: nil), now = k == 0 ? Renderer.buildFile(d, photo: nil).count : 0, same = FaceSame.mark(L).look == FaceSame.mark(Renderer.layout(d, photo: nil)).look
                    Festive.force = nil
                    sheet.draw(Renderer.compose(L).scaled(W, H), CGFloat(i % 5 * W), CGFloat(i / 5 * H))
                    lines.append("SÜS|\(Festive.kinds[k].key)|\(n)|\(was) → \(now)|kararlı=\(same)")
                }
            }
            if let p = UIImage(cgImage: sheet.cgImage).pngData() { try? p.write(to: dir.appendingPathComponent("zz-sus-\(k).png")) }
        }
        // bütün kadranlar kar ile: hangilerinde süs çıkıyor, dosya sınırı aşılıyor mu
        var got = 0, none: [String] = [], over: [String] = []
        for (q, g) in Gallery.all.filter({ !FaceNumber.hidden($0.template) }).enumerated() where q % 4 == 0 {
            autoreleasepool {
                var d = Design(); d.template = g.template
                let a = Renderer.layout(d, photo: nil).bg.pixels(); Festive.force = 0
                let b = Renderer.layout(d, photo: nil).bg.pixels(), z = q % 40 == 0 ? Renderer.buildFile(d, photo: nil).count : 0; Festive.force = nil
                if a != b { got += 1 } else { none.append(g.name) }
                if z > 370_000 { over.append("\(g.name) \(z)") }
            }
        }
        lines.append("SÜSTOPLAM|çıkan \(got)|çıkmayan \(none.count)|büyük \(over.joined(separator: ", "))"); lines.append("SÜSYOK|" + none.joined(separator: ", "))
    }
}
