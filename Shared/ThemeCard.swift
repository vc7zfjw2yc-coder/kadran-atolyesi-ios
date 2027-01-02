import SwiftUI
import UIKit

/// Ortak temanın telefondaki yüzü: ana ekrandaki büyük widget. Uygulamadaki Ortak tema sayfasında da aynısı görünür.
/// Ölçüler 410 birim genişliğe göre, saatteki kadranla aynı yerlerde. Saat yazısı kendisi ilerler. Yönetici: Ali Kıyak
struct ThemeData {
    var city = "Mamak", temp = 3, hi = 8, lo = 1, icon = "parcali", word = "Parçalı bulutlu", battery: Int? = 62
    var days: [(String, String, Int)] = [("Paz", "yagmur", 5), ("Pzt", "parcali", 7), ("Sal", "gunes", 8)]
    var at = Date(), ok = true
    static let sample = ThemeData()
    static func icon(_ c: Int, _ day: Bool) -> String {
        switch c {
        case 0: return day ? "gunes" : "ay"
        case 1, 2: return day ? "parcali" : "parcaliay"
        case 3: return "bulut"
        case 45, 48: return "sis"
        case 71...77, 85, 86: return "kar"
        case 95...99: return "firtina"
        default: return "yagmur"
        }
    }
}

struct ThemeCard: View {
    static let link = TimerLink("tema")
    /// ThemePair sırası: 0 Kumsal, 1 Ankara Kalesi, 2 Siyah ve bej, 3 Palmiye, 4 Yaprak saat, 5 Siyah beyaz, 6 Kündekâri, 7 Kapadokya, 8 Galata, 9 Göl, 10 Orman
    static let files = ["kumsal", "kale", "", "palmiye", "", "siyahbeyaz", "kundekari", "kapadokya", "galata", "gol", "orman"]
    let theme: Int, alarm: String, data: ThemeData
    /// Kilit ekranı resmi: saat iPhone'un kendi saatidir, burada yalnız hava, gün ve tarih çizilir
    var lock = false

    static func picture(_ n: String) -> Image? { Bundle.main.url(forResource: n, withExtension: n.hasPrefix("tw_") ? "jpg" : "png").flatMap { UIImage(contentsOfFile: $0.path) }.map { Image(uiImage: $0) } }
    private static let tr = Locale(identifier: "tr_TR")
    private func day(_ f: String) -> String { let d = DateFormatter(); d.locale = Self.tr; d.dateFormat = f; return d.string(from: data.at) }
    private func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
    private func sf(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { .systemFont(ofSize: z, weight: w) }
    private func pop(_ n: String, _ z: CGFloat) -> UIFont { UIFont(name: "Poppins-" + n, size: z) ?? .systemFont(ofSize: z) }

    var body: some View { if lock { AnyView(lockBody) } else { AnyView(cardBody) } }
    private var cardBody: some View {
        GeometryReader { g in
            ZStack(alignment: .topLeading) {
                Color.clear
                switch theme {
                case 3: palm
                case 4: flip
                case 5: mono
                case 6: carved
                default: plain(dy: theme == 7 ? 132 : theme == 10 ? 96 : theme == 1 ? -14 : 8, card: theme == 1 ? 142 : 0, glass: glass)
                }
            }
            .frame(width: 410, height: 429, alignment: .topLeading)
            .scaleEffect(g.size.width / 410, anchor: .topLeading)
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
        .background(ThemeCard.ground(theme))
        .clipped()
        .environment(\.locale, Self.tr)
    }
    @ViewBuilder static func ground(_ t: Int) -> some View {
        if files.indices.contains(t), let p = picture("tw_" + files[t]) { Color.black.overlay(p.resizable().scaledToFill()).clipped() } else { t == 4 ? Color(red: 47 / 255, green: 47 / 255, blue: 48 / 255) : Color.black }
    }

    // MARK: parçalar
    /// Yazı çizgisi base'de. al: -1 x'ten başlar, 0 ortalı, 1 x'te biter
    private func put<V: View>(_ v: V, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ al: Int, _ maxW: CGFloat) -> some View {
        v.font(Font(f)).lineLimit(1).minimumScaleFactor(0.6)
            .frame(width: maxW, height: f.lineHeight, alignment: al < 0 ? .leading : al > 0 ? .trailing : .center)
            .offset(x: al < 0 ? x : al > 0 ? x - maxW : x - maxW / 2, y: base - f.ascender)
    }
    private func t(_ s: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: Color, al: Int = -1, maxW: CGFloat = 320) -> some View { put(Text(s).foregroundColor(c), f, x, base, al, maxW) }
    private func clock(_ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: Color) -> some View { put(Text(data.at, style: .time).monospacedDigit().foregroundColor(c), f, x, base, -1, 360) }
    private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ c: Color) -> some View { RoundedRectangle(cornerRadius: r).fill(c).frame(width: w, height: h).offset(x: x, y: y) }
    @ViewBuilder private func icon(_ n: String, _ cx: CGFloat, _ cy: CGFloat, _ h: CGFloat) -> some View {
        let w = h * 294 / 164
        if let p = Self.picture("kh_" + n) { p.resizable().interpolation(.high).frame(width: w, height: h).offset(x: cx - w / 2, y: cy - h / 2) }
    }
    private var deg: String { data.ok ? "\(data.temp)°" : "--" }
    private var range: String { data.ok ? "\(data.hi)° / \(data.lo)°" : "--" }
    private var power: String { data.battery.map { "%\($0)" } ?? "" }

    // MARK: temalar
    private var palm: some View {
        let ink = rgb(20, 44, 56), cyan = rgb(140, 222, 238), a = pop("Medium", 18)
        return ZStack(alignment: .topLeading) {
            if !lock {
                clock(pop("Light", 80), 40, 183, ink)
                box(262, 120, 111, 34, 17, cyan); t(day("EEEE"), pop("Medium", 17), 317.5, 143, ink, al: 0, maxW: 106)
            }
            Circle().fill(rgb(24, 50, 60)).frame(width: 122, height: 122).offset(x: 40, y: 215)
            t(deg, pop("Light", 42), 104, 269, cyan, al: 0, maxW: 110)
            icon(data.icon, 101, 302, 50)
            ForEach(Array(data.days.prefix(3).enumerated()), id: \.offset) { k, d in
                let x = 179 + 66 * CGFloat(k)
                box(x, 217, 57, 122, 28, cyan)
                t(d.0, pop("Medium", 16), x + 28.5, 242, ink, al: 0, maxW: 54); icon(d.1, x + 28.5, 278, 29)
                t("\(d.2)°", pop("Medium", 16), x + 30, 324, ink, al: 0, maxW: 54)
            }
            t(day("d MMMM yyyy"), a, 41, 371, ink, maxW: 210); t(data.city, a, 373, 371, ink, al: 1, maxW: 130)
            t(data.word, a, 41, 398, ink, maxW: 210); t(data.battery == nil ? "" : "Pil " + power, a, 373, 398, ink, al: 1, maxW: 130)
        }
    }
    /// "13:20" yazısının yalnız ilk ya da son iki rakamı: saat yazısı kendisi ilerler, widget her dakika yenilenmez
    private func half(_ first: Bool, _ f: UIFont) -> some View {
        let w = ceil(("00" as NSString).size(withAttributes: [.font: UIFont.monospacedDigitSystemFont(ofSize: f.pointSize, weight: .semibold)]).width) + 1
        return Text(data.at, style: .time).monospacedDigit().font(Font(f)).foregroundColor(.white).fixedSize().frame(width: w, alignment: first ? .leading : .trailing).clipped()
    }
    private func leaf(_ x: CGFloat, _ first: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12).fill(rgb(28, 28, 29))
            half(first, sf(54, .semibold))
            Rectangle().fill(rgb(66, 66, 68)).frame(height: 3).padding(.horizontal, 4)
        }.frame(width: 99, height: 88).offset(x: x, y: 27)
    }
    private var hello: Text {
        let a: Text = Text("Merhaba ") + Text("Ali").bold()
        let b: Text = Text(", bugün ") + Text(data.city).bold()
        return a + b
    }
    private var range2: Text {
        let a: Text = Text("en çok ").foregroundColor(rgb(240, 96, 50)) + Text("\(data.hi)°").bold()
        let b: Text = Text(", ") + Text("en az ").foregroundColor(rgb(96, 130, 250))
        let c: Text = Text("\(data.lo)°").bold() + Text(", hava " + data.word.lowercased(with: Self.tr))
        return a + b + c
    }
    private var flip: some View {
        let gray = rgb(202, 202, 204), orange = rgb(238, 140, 50), cx: CGFloat = 213, cy: CGFloat = 268.5
        func at(_ r: CGFloat, _ a: CGFloat) -> CGPoint { CGPoint(x: cx + r * cos(a * .pi / 180), y: cy + r * sin(a * .pi / 180)) }
        let arc = Path { p in
            let o = Array(stride(from: CGFloat(-84), through: 62, by: 2))
            p.addLines(o.map { at(112, $0) } + o.reversed().map { at(61, $0) }); p.closeSubpath()
        }
        return ZStack(alignment: .topLeading) {
            if !lock {
                leaf(38, true); leaf(147, false)
                t("Alarm", sf(18, .medium), 262, 59, gray, maxW: 120); t(alarm, sf(24, .medium), 262, 86, orange, maxW: 120)
            }
            t(day("d MMMM yyyy"), sf(24, .semibold), 38, 171, gray, maxW: 240); t(day("EEEE"), sf(20, .regular), 38, 198, gray)
            box(38, 220, 226, 97, 48, rgb(36, 36, 37)); t(data.ok ? "\(data.temp)°C" : "--", sf(42, .regular), 106, 284, gray, al: 0, maxW: 122)
            Circle().fill(rgb(50, 50, 52)).overlay(Circle().stroke(rgb(120, 110, 100), lineWidth: 1.4)).frame(width: 81, height: 81).offset(x: cx - 40.5, y: cy - 40.5)
            icon(data.icon, cx, cy, 42)
            arc.fill(rgb(22, 22, 22)); arc.stroke(orange, lineWidth: 1.6)
            ForEach(Array(zip(lock ? [] : ["P", "İ", "L"], [-64, -44, -25] as [CGFloat])), id: \.0) { s, a in
                let q = at(86, a)
                Text(s).font(Font(sf(20, .medium))).foregroundColor(orange).frame(width: 30, height: 30).rotationEffect(.degrees(Double(a) + 90)).offset(x: q.x - 15, y: q.y - 15)
            }
            if lock { t("↑\(data.hi)°", sf(19, .medium), 284, 228, orange, al: 0, maxW: 56) }
            t(lock ? "↓\(data.lo)°" : data.battery == nil ? "--" : power, sf(18, .medium), 295, 298, orange, al: 0, maxW: 56)
            VStack(alignment: .leading, spacing: 5) {
                hello
                range2
            }.font(Font(sf(19, .regular))).foregroundColor(gray).lineLimit(1).minimumScaleFactor(0.6).frame(width: 336, alignment: .leading).offset(x: 38, y: 373)
        }
    }
    private var mono: some View {
        let ink = rgb(14, 14, 14)
        return ZStack(alignment: .topLeading) {
            box(46, 208, 318, 182, 3, rgb(224, 225, 227))
            if lock { t(data.city, sf(28, .bold), 62, 250, ink, maxW: 120) } else { clock(sf(32, .bold), 62, 250, ink) }
            t(deg + "  " + data.word, sf(18, .medium), 349, 250, ink, al: 1, maxW: 185)
            box(62, 262, 287, 3, 0, ink)
            ForEach(Array(["B", "U", "G", "Ü", "N"].enumerated()), id: \.offset) { i, s in
                let x = 62 + 58.6 * CGFloat(i), f = sf(40, .bold)
                box(x, 276, 52.6, 56, 6, ink); t(s, f, x + 26.3, 304 + f.capHeight / 2, .white, al: 0, maxW: 52)
            }
            t(day("EEEE, d MMMM yyyy"), sf(22, .medium), 62, 368, ink, maxW: 287)
        }
    }
    private var carved: some View {
        let pale = rgb(236, 236, 234), orange = rgb(245, 82, 30), g = pop("Light", 20), s = day("EEEE"), cut = s == "Pazartesi" ? 5 : 4
        return ZStack(alignment: .topLeading) {
            if !lock { clock(pop("Medium", 48), 45, 172, pale); box(45, 183, 60, 2.6, 0, orange) }
            t("Bugün", g.withSize(34), 45, 236, rgb(206, 206, 204)).italic()
            put(Text(String(s.prefix(cut))).foregroundColor(orange) + Text(String(s.dropFirst(cut))).foregroundColor(rgb(128, 128, 126)), pop("Medium", 60), 43, 290, -1, 330)
            box(45, 320, 65, 1.6, 0, pale); t(day("d MMMM yyyy").uppercased(with: Self.tr), pop("Medium", 21), 124, 327, pale, maxW: 250)
            t(data.city + " " + deg + ", " + data.word.lowercased(with: Self.tr), g, 45, 363, pale, maxW: 330)
            t(data.ok ? "En yüksek \(data.hi)°, en düşük \(data.lo)°" : "", g, 45, 392, pale, maxW: 330)
        }
    }
    private var glass: Color {
        switch theme {
        case 8: return Color(red: 0.24, green: 0.1, blue: 0).opacity(0.38)
        case 9: return .white.opacity(0.14)
        case 10: return Color(red: 0.03, green: 0.07, blue: 0.15).opacity(0.58)
        case 2: return .white.opacity(0.1)
        default: return Color(red: 0.06, green: 0.09, blue: 0.2).opacity(0.34)
        }
    }
    private func plain(dy top: CGFloat, card: CGFloat, glass: Color) -> some View {
        let dy = top + card
        return ZStack(alignment: .topLeading) {
            if !lock {
                clock(sf(104, .light), 32, 122 + top, .white)
                t(day("d MMMM EEEE"), sf(23, .medium), 40, 159 + top, .white)
            }
            box(30, 180 + dy, 350, 104, 30, glass)
            t(deg, sf(48, .light), 50, 249 + dy, .white, maxW: 92); icon(data.icon, 158, 232 + dy, 40)
            ForEach(Array(data.days.prefix(3).enumerated()), id: \.offset) { k, d in
                let x = 228 + 58 * CGFloat(k)
                t(d.0, sf(16, .medium), x, 206 + dy, .white, al: 0, maxW: 56); icon(d.1, x, 232 + dy, 27); t("\(d.2)°", sf(18, .medium), x + 2, 272 + dy, .white, al: 0, maxW: 56)
            }
        }
    }

    // MARK: kilit ekranı
    /// 410 x 887 birim. Yazıların yeri fotoğrafa göre: iPhone saatinin altında, el feneri ve kamera tuşlarının üstünde
    private var lockBody: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            switch theme {
            case 3: palm.offset(y: 222); stamp(41, 648, rgb(20, 44, 56))
            case 4: flip.offset(y: 240); stamp(38, 690, rgb(150, 150, 152))
            case 5: mono.offset(y: 330); stamp(62, 742, rgb(225, 225, 225))
            case 6: carved.scaleEffect(0.74, anchor: .topLeading).offset(y: 235); stamp(33, 555, rgb(150, 150, 148))
            default:
                let y: CGFloat = [0: 440, 1: 385, 2: 430, 7: 615, 8: 640, 9: 640, 10: 362][theme] ?? 620
                plain(dy: y - 180, card: 0, glass: glass); stamp(46, y + 126, .white)
            }
        }
        .frame(width: 410, height: 887, alignment: .topLeading)
    }
    /// "Mamak · 12:00": resmin hangi havayla çizildiği görünsün
    private func stamp(_ x: CGFloat, _ base: CGFloat, _ c: Color) -> some View { t("\(data.city) · \(day("HH:mm")) havası", sf(14, .medium), x, base, c.opacity(0.85)) }
}
