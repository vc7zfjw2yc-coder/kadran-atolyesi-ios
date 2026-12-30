import SwiftUI
import UserNotifications

/// "Pil sabaha yetmez" uyarısı ekranı kaplasın: saate kısa süreliğine sade bir uyarı kadranı yüklenir, saat titrer,
/// süre dolunca (ya da şarja takılınca) seçili kadran kendiliğinden geri gelir. Yönetici: Ali Kıyak
enum FaceAlert {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.object(forKey: "sBatFull") as? Bool ?? true }
    /// Dakika; 0: şarja takana kadar (en geç pilin yetmesi gereken saate kadar)
    static var minutes: Int { ud.object(forKey: "sBatFullMin") as? Int ?? 5 }
    /// Yedek bildirim: uyarı kadranı bu kadar dakikada gidemediyse yalnız bildirim gelir
    static let fallback = 4

    /// Uyarı kadranı şu an saatte
    static var active: Bool { ud.bool(forKey: "faActive") }
    /// Uyarı bitti, seçili kadran geri yüklenmeli (gidene kadar durur, uygulama kapansa da unutulmaz)
    static var restoring: Bool { ud.bool(forKey: "faRestore") }
    static var justReleased: Bool { Date().timeIntervalSince(ud.object(forKey: "faReleased") as? Date ?? .distantPast) < 180 }

    // MARK: Yazı stili

    static let styles = ["Sade", "Yuvarlak", "Dar", "Tırnaklı", "İnce"]
    static var style: Int { max(0, min(styles.count - 1, ud.integer(forKey: "faStyle"))) }
    static let colors: [UIColor] = [.white, UIColor(red: 1, green: 0.42, blue: 0.38, alpha: 1), UIColor(red: 1, green: 0.7, blue: 0.25, alpha: 1),
                                    UIColor(red: 1, green: 0.85, blue: 0.29, alpha: 1), UIColor(red: 0.31, green: 0.84, blue: 0.48, alpha: 1),
                                    UIColor(red: 0.35, green: 0.72, blue: 1, alpha: 1), UIColor(red: 0.73, green: 0.64, blue: 1, alpha: 1)]
    static let colorNames = ["Beyaz", "Kırmızı", "Turuncu", "Sarı", "Yeşil", "Mavi", "Mor"]
    static var color: Int { max(0, min(colors.count - 1, ud.integer(forKey: "faColor"))) }

    /// iPhone'un kendi yazı tipinin çeşitleri
    static func font(_ style: Int, _ size: CGFloat, title: Bool) -> UIFont {
        func made(_ w: UIFont.Weight, _ d: UIFontDescriptor.SystemDesign) -> UIFont {
            let f = UIFont.systemFont(ofSize: size, weight: w)
            guard let q = f.fontDescriptor.withDesign(d) else { return f }
            return UIFont(descriptor: q, size: size)
        }
        switch style {
        case 1: return made(title ? .heavy : .semibold, .rounded)
        case 2: return UIFont.systemFont(ofSize: size, weight: title ? .bold : .medium, width: .condensed)
        case 3: return made(title ? .bold : .medium, .serif)
        case 4: return UIFont.systemFont(ofSize: size, weight: title ? .regular : .light)
        default: return UIFont.systemFont(ofSize: size, weight: title ? .bold : .medium)
        }
    }

    /// Ayar sayfasındaki örnek
    static func sample(_ style: Int, _ color: Int) -> UIImage {
        UIImage(cgImage: Renderer.compose(layout("23:50", level: 18, style: style, color: color)).cgImage)
    }

    // MARK: Kadran

    static func layout(_ end: String, level: Int, style: Int = FaceAlert.style, color: Int = FaceAlert.color, kind: BatteryForecast.Kind = .night) -> Renderer.Layout {
        let bg = Gallery.black(), c = bg.ctx, mid = CGFloat(Renderer.W) / 2
        // mor simge
        c.setFillColor(UIColor(red: 0.48, green: 0.36, blue: 1, alpha: 1).cgColor)
        c.fillPart(UIBezierPath(roundedRect: CGRect(x: mid - 48, y: 112, width: 96, height: 96), cornerRadius: 25))
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(6)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: mid - 21, y: 136, width: 42, height: 48), cornerRadius: 13))
        c.setLineWidth(5.5); c.setLineCap(.round); c.setLineJoin(.round)
        c.move(to: CGPoint(x: mid, y: 148)); c.addLine(to: CGPoint(x: mid, y: 161)); c.addLine(to: CGPoint(x: mid + 8, y: 166)); c.strokePath()
        // yazılar kenara taşmasın
        func line(_ t: String, _ size: CGFloat, title: Bool, _ col: UIColor, _ cy: CGFloat) {
            var z = size
            while z > 18, Renderer.advance(font(style, z, title: title), t) > 350 { z -= 1 }
            Gallery.hwText(bg, t, font(style, z, title: title), mid, cy, col)
        }
        let soft = UIColor(white: 0.88, alpha: 1), gray = UIColor(white: 0.75, alpha: 1)
        let big: CGFloat = style == 2 ? 1.28 : 1   // dar harfler daha uzun yazılır
        line(kind.title, 37 * big, title: true, colors[color], 254)
        line("Pil \(end) gibi biter.", 31 * big, title: false, soft, style == 2 ? 311 : 314)
        line(kind.tail, 31 * big, title: false, soft, style == 2 ? 357 : 355)
        // pil çerçevesi ve "%"
        let red = UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1)
        c.setStrokeColor(UIColor(white: 0.6, alpha: 1).cgColor); c.setLineWidth(3)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: 136, y: 410, width: 58, height: 29), cornerRadius: 8))
        c.setFillColor(UIColor(white: 0.6, alpha: 1).cgColor); c.fillBox(CGRect(x: 198, y: 419, width: 4, height: 11))
        let pct = Renderer.textImage(font(style, 32, title: style != 4), "%", red)
        bg.draw(pct, 212, CGFloat(424 - pct.h / 2))

        var L = Renderer.Layout(bg: bg)
        // saat: canlı rakamlar, ortada sabit iki nokta
        let cd = Renderer.digitSet(font(style, 40, title: false), gray, gray), now = Templates.now(), cy = 64
        Gallery.hwText(bg, ":", font(style, 40, title: false), mid, CGFloat(cy) - 3, gray)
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
        let nd = Renderer.digitSet(font(style, 32, title: style != 4), red, red)
        L.items.append(Renderer.Item(6, nd.imgs, 212 + pct.w, 424 - nd.h / 2, type: DataType.battery, align: Align.left, dw: nd.w, dh: nd.h, sample: level))
        return L
    }

    // MARK: Gönder ve geri al

    /// Uyarı kadranını yükler; ekrana gelince saati titreten mesajı gönderir
    static func begin(end: Date, kind: BatteryForecast.Kind = .night, test: Bool, _ done: @escaping (Bool, String) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId else { done(false, "Önce saati seç."); return }
        guard !Coach.active else { done(false, "Saatte Pomodoro, koşu ya da sayaç ekranı duruyor."); return }
        // kadranın içinde gizli uyarı varsa yükleme gerekmez
        if carries { beginLive(end: end, kind: kind, test: test, done); return }
        guard !m.busy, !m.up.busy else { done(false, "Saate başka bir şey gönderiliyor, biraz sonra yeniden dene."); return }
        let level = BatteryLog.all().last?.v ?? m.battery ?? 20
        guard level > 5 else { done(false, "Pil çok az, kadran yüklenmedi."); return }
        let at = BatteryForecast.clock(end)
        m.busy = true; m.progress = 0
        m.up.keep(id: id)
        DispatchQueue.global(qos: .userInitiated).async {
            let data = Renderer.build(layout(at, level: level, kind: kind), Design(), kind: 1)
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
                    ud.set(false, forKey: "faLiveMode")
                    let sec = started(kind: kind, test: test)
                    let title = kind.title, body = kind.body(end)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { m.sendNotice(title, body, quiet: true) }
                    if !test {
                        // 3. dakikada bir kez daha: telefona bildirim (saate de düşer); uygulama açıksa doğrudan saate
                        clearNotices()
                        notice(kind, end, after: 180)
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
    /// Süre doldu ya da saat şarja takıldı
    static var expired: Bool {
        Date() >= (ud.object(forKey: "faUntil") as? Date ?? .distantPast) || (!ud.bool(forKey: "faTest") && charging)
    }
    /// Uyarı saatte göründü: süresini başlatır
    static func started(kind: BatteryForecast.Kind, test: Bool) -> TimeInterval {
        let sec: TimeInterval = test ? 60 : minutes > 0 ? Double(minutes) * 60 : max(3600, kind.deadline.timeIntervalSinceNow)
        ud.set(Date().addingTimeInterval(sec), forKey: "faUntil")
        ud.set(test, forKey: "faTest")
        ud.set(false, forKey: "faRestore")
        ud.set(true, forKey: "faActive")
        return sec
    }

    /// Uyarı kadranı dursun mu? Süre dolduysa ya da saat şarja takıldıysa geri yüklemeyi başlatır ve false döner
    static func holding() -> Bool {
        if Coach.active { Coach.tick(); return true }
        if live || carries { liveTick() }
        guard blocking else { return false }
        if !expired { return true }
        ud.set(false, forKey: "faActive")
        ud.set(true, forKey: "faRestore")
        ud.set(Date(), forKey: "faReleased")
        if !ud.bool(forKey: "faTest"), charging { clearNotices() }
        return false
    }
    /// Seçili kadran saate gitti. hidden: yeni kadranın içinde gizli uyarı var
    static func restored(hidden: Bool) {
        // yüklemesiz uyarı sürüyor: yeni kadranda yer yoksa bekler, sığan kadrana dönünce yine görünür (süresi ya da şarj bitirir)
        if live { return }
        ud.set(false, forKey: "faActive")
        ud.set(false, forKey: "faRestore")
        ud.set(false, forKey: "faLiveMode")
        ud.set(0, forKey: "faLive")
        ud.set(0, forKey: "faLiveSent")
    }

    /// Dakikalık kontrol: bakılacak saatte pil yetmeyecekse uyarı kadranını gönderir. true: bu dakikayı kullandı
    static func timeTick() -> Bool {
        guard on, !active, !restoring, !Coach.active, !WatchSport.active, !WayFinder.temp else { return false }
        let now = Date(), cal = Calendar.current, m = Model.shared, today = BatteryForecast.dayKey(now)
        for k in BatteryForecast.Kind.allCases where k.on {
            guard let at = cal.date(bySettingHour: k.at / 60, minute: k.at % 60, second: 0, of: now),
                  now >= at, now < at.addingTimeInterval(Double(fallback) * 60 - 30),
                  ud.string(forKey: k.setKey) == today, ud.string(forKey: k.faceKey) != today,
                  !ud.bool(forKey: "faceBroken"), m.deviceId != nil, !m.busy, !m.up.busy else { continue }
            let a = BatteryLog.all()
            guard let e = BatteryForecast.shortfall(a, k), (a.last?.v ?? 0) > 5 else { continue }
            m.up.rssi { v in
                guard Model.strong(v), !m.busy, !m.up.busy, !active else { return }
                begin(end: e, kind: k, test: false) { ok, _ in if ok { ud.set(today, forKey: k.faceKey) } }
            }
            return true
        }
        return false
    }
}

/// Akıllı özelliklerdeki satır: uyarı ekranı sayfasını açar
struct FaceAlertRows: View {
    let acc: Color
    @AppStorage("sBatFull") private var full = true
    @State private var open = false
    init(acc: Color) { self.acc = acc }

    var body: some View {
        Button { open = true } label: {
            HStack {
                Text("Uyarı ekranı").foregroundColor(.uiInk)
                Spacer()
                Text(full ? "Ekranı kaplar" : "Yalnız bildirim").foregroundColor(.gray)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(Color.tone(0.42))
            }
            .frame(minHeight: 40).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $open) { FaceAlertView() }
    }
}

/// Uyarı ekranının örnekleri: bir kez çizilir, renk değişince büyük örnek yenilenir
final class FaceAlertThumbs: ObservableObject {
    @Published var big: UIImage?
    @Published var small: [Int: UIImage] = [:]
    private var made: [String: UIImage] = [:]
    private let q = DispatchQueue(label: "uyari-ornek", qos: .userInitiated)

    func load(_ style: Int, _ color: Int) {
        q.async {
            let key = "\(style)-\(color)"
            let b = self.made[key] ?? FaceAlert.sample(style, color)
            self.made[key] = b
            DispatchQueue.main.async { self.big = b }
        }
        guard small.isEmpty else { return }
        q.async {
            for i in FaceAlert.styles.indices {
                let im = FaceAlert.sample(i, 0)
                DispatchQueue.main.async { self.small[i] = im }
            }
        }
    }
}

/// Uyarı ekranı: örnek, yazı stili, başlık rengi, süre ve deneme. Yönetici: Ali Kıyak
struct FaceAlertView: View {
    @AppStorage("sBatFull") private var full = true
    @AppStorage("sBatFullMin") private var minutes = 5
    @AppStorage("faStyle") private var style = 0
    @AppStorage("faColor") private var color = 0
    @State private var msg = ""
    @State private var working = false
    @State private var shown = FaceAlert.active
    @StateObject private var thumbs = FaceAlertThumbs()
    @Environment(\.dismiss) private var dismiss
    init() {}

    private func face(_ im: UIImage?, _ w: CGFloat) -> some View {
        ZStack {
            Color.black
            if let im = im { Image(uiImage: im).resizable() } else { ProgressView() }
        }
        .frame(width: w, height: w * 502 / 410).clipShape(RoundedRectangle(cornerRadius: w * 0.21))
    }
    private func head(_ t: String) -> some View {
        Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Color.tone(0.62)).padding(.leading, 6).padding(.top, 6)
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    face(thumbs.big, 160).frame(maxWidth: .infinity).padding(.bottom, 4)
                    head("Yazı stili")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(FaceAlert.styles.indices, id: \.self) { i in styleButton(i) }
                        }
                        .padding(5)
                    }
                    head("Başlık rengi")
                    HStack(spacing: 0) {
                        ForEach(FaceAlert.colors.indices, id: \.self) { i in colorButton(i) }
                    }
                    .padding(.vertical, 12).padding(.horizontal, 6)
                    .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
                    settings
                    tryButton
                    if shown {
                        Button("Saatteki uyarıyı kapat") { FaceAlert.dismiss(); shown = false; msg = "Uyarı kapatılıyor." }.buttonStyle(Pill())
                    }
                    if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
                    Text((HideTimer.ready ? "Yüklemesiz sayaç açık: uyarı kadranının içinde, sayacın yerinde çıkar, \"Yükseltiliyor\" ekranı gelmez. Aşağıdakiler yalnız yüklenen ekran içindir. " : "") + "Saate kısa süreliğine uyarı kadranı yüklenir ve saat titrer, 3. dakikada bir kez daha haber verir. Süre dolunca ya da saat şarja takılınca kadranın kendiliğinden geri gelir. Telefon saate yakın, \"Hava durumunu arka planda canlı tut\" açık olmalı; yoksa yalnız bildirim gelir.\n\n\"Saatteki uyarıyı kapat\" düğmesi uyarı saatteyken burada, 3. dakikadaki telefon bildiriminde de basılı tutunca çıkar; kadranın yeniden yüklenir. Yazı stilini, rengini ya da bu ayarları değiştirince kadranı bir kez Saate gönder.")
                        .font(.footnote).foregroundColor(.gray).padding(.horizontal, 6)
                }
                .padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle("Uyarı ekranı").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
        .onAppear { thumbs.load(FaceAlert.style, FaceAlert.color) }
        .onChange(of: style) { v in thumbs.load(v, color) }
        .onChange(of: color) { v in thumbs.load(style, v) }
        .onChange(of: full) { _ in BatteryForecast.check() }
    }

    private func styleButton(_ i: Int) -> some View {
        Button { style = i } label: {
            VStack(spacing: 7) {
                face(thumbs.small[i], 96)
                    .padding(4).overlay(RoundedRectangle(cornerRadius: 24).stroke(style == i ? ContentView.violet : Color.clear, lineWidth: 3))
                Text(FaceAlert.styles[i]).font(.system(size: 14, weight: style == i ? .semibold : .regular))
                    .foregroundColor(style == i ? ContentView.violet : Color.uiInk)
            }
        }
        .buttonStyle(.plain).accessibilityAddTraits(style == i ? .isSelected : [])
    }
    private func colorButton(_ i: Int) -> some View {
        Button { color = i } label: {
            Circle().fill(Color(uiColor: FaceAlert.colors[i])).frame(width: 32, height: 32)
                .overlay(Circle().stroke(Color.tone(0.24), lineWidth: 1))
                .padding(4).overlay(Circle().stroke(color == i ? ContentView.violet : Color.clear, lineWidth: 3))
                .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(FaceAlert.colorNames[i]).accessibilityAddTraits(color == i ? .isSelected : [])
    }
    private var settings: some View {
        VStack(spacing: 0) {
            Toggle("Uyarı ekranı kaplasın", isOn: $full).tint(ContentView.violet).padding(.horizontal, 14).frame(height: 54)
            if full {
                Rectangle().fill(Color.tone(0.24)).frame(height: 0.7).padding(.leading, 14)
                HStack {
                    Text("Ekranda kalsın")
                    Spacer()
                    Picker("Ekranda kalsın", selection: $minutes) {
                        Text("5 dk").tag(5); Text("15 dk").tag(15); Text("30 dk").tag(30); Text("Şarja takana kadar").tag(0)
                    }.labelsHidden().tint(ContentView.violet)
                }
                .padding(.leading, 14).padding(.trailing, 4).frame(height: 54)
            }
        }
        .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill)).padding(.top, 4)
    }
    private var tryButton: some View {
        Button(working ? "Gönderiliyor…" : "Dene: uyarıyı saatte 1 dakika göster") {
            working = true; msg = "Uyarı kadranı gönderiliyor, saat ve telefon yakın dursun."
            FaceAlert.begin(end: BatteryForecast.end(BatteryLog.all()) ?? Date().addingTimeInterval(3 * 3600), test: true) { _, t in
                working = false; msg = t; shown = FaceAlert.active
                DispatchQueue.main.asyncAfter(deadline: .now() + 63) { shown = FaceAlert.active }
            }
        }
        .buttonStyle(Pill(fill: ContentView.violet)).disabled(working)
    }
}
