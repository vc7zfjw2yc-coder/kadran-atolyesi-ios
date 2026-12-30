import UIKit

/// Ay kadranı: ayın bugünkü hali, gökyüzündeki yolu, doğuş ve batışı (Ali'nin gönderdiği görseldeki düzen).
/// Saat canlı; ay ve yolu çizili, gündüz birkaç saatte bir kadran yenilenir. Yönetici: Ali Kıyak
enum MoonFace {
    static let name = "Ay yolu"
    struct Sky { let alt: Double, angle: Double, lit: Double }

    /// Kısa ay hesabı (yaklaşık 0,3 derece): yükseklik, güneşle açı, aydınlık oran
    static func sky(_ d: Date, _ lat: Double, _ lon: Double) -> Sky {
        let r = Double.pi / 180, n = d.timeIntervalSince1970 / 86400 - 10957.5
        let L = 218.316 + 13.176396 * n, M = (134.963 + 13.064993 * n) * r, F = (93.272 + 13.229350 * n) * r, D = (297.850 + 12.190749 * n) * r, S = (357.529 + 0.98560028 * n) * r
        var lo = L + 6.289 * sin(M) + 1.274 * sin(2 * D - M) + 0.658 * sin(2 * D)
        lo += 0.214 * sin(2 * M) - 0.186 * sin(S) - 0.114 * sin(2 * F)
        var la = 5.128 * sin(F) + 0.281 * sin(M + F)
        la += 0.278 * sin(M - F) + 0.173 * sin(2 * D - F)
        let e = 23.436 * r, a = lo * r, b = la * r
        let ra = atan2(sin(a) * cos(e) - tan(b) * sin(e), cos(a)), de = asin(sin(b) * cos(e) + cos(b) * sin(e) * sin(a))
        let ha = (280.46062 + 360.98564737 * n + lon) * r - ra, p = lat * r
        var al = asin(sin(p) * sin(de) + cos(p) * cos(de) * cos(ha)) / r
        al -= 0.95 * cos(al * r) - 0.03
        let sun = 280.459 + 0.98564736 * n + 1.915 * sin(S) + 0.02 * sin(2 * S)
        var el = (lo - sun).truncatingRemainder(dividingBy: 360)
        if el < 0 { el += 360 }
        return Sky(alt: al, angle: el, lit: (1 - cos(el * r) * cos(b)) / 2)
    }
    /// Şu an gökteyse bu geçişin, değilse sıradaki geçişin doğuşu ve batışı (dakika, şimdiye göre)
    static func pass(_ now: Date, _ lat: Double, _ lon: Double) -> (rise: Double, set: Double)? {
        func g(_ m: Double) -> Double { sky(now.addingTimeInterval(m * 60), lat, lon).alt }
        let up = g(0) > 0
        var rise: Double? = nil, set: Double? = nil, last = g(0)
        if up {
            for i in 1...400 { let m = Double(-4 * i), v = g(m); if v <= 0 { rise = m + 4 * (-v) / (last - v); break }; last = v }
            last = g(0)
        }
        for i in 1...720 {
            let m = Double(4 * i), v = g(m)
            if rise == nil, last <= 0, v > 0 { rise = m - 4 * v / (v - last) }
            else if rise != nil, last > 0, v <= 0 { set = m - 4 * (-v) / (last - v); break }
            last = v
        }
        guard let a = rise, let b = set else { return nil }
        return (a, b)
    }
    static func phase(_ el: Double) -> String {
        ["Yeni ay", "Büyüyen hilal", "İlk dördün", "Şişkin ay", "Dolunay", "Küçülen şişkin ay", "Son dördün", "Küçülen hilal"][Int(((el + 22.5).truncatingRemainder(dividingBy: 360)) / 45)]
    }

    private static let surface: [Double] = {
        let n = size
        guard let u = Bundle.main.url(forResource: "ay-yuzey", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage else { return [Double](repeating: 0.8, count: n * n) }
        let b = Bitmap(n, n); b.draw(im, CGRect(x: 0, y: 0, width: n, height: n))
        return b.pixels().map { Double($0 & 0xff) / 255 * 1.15 }
    }()
    private static let size = 116
    private static func disk(_ el: Double) -> CGImage? {
        let n = size, s = el * .pi / 180, lx = sin(s), lz = -cos(s), h = Double(n) / 2
        var px = [UInt8](repeating: 0, count: n * n * 4)
        for y in 0..<n { for x in 0..<n {
            let X = (Double(x) - h + 0.5) / h, Y = (Double(y) - h + 0.5) / h, q = X * X + Y * Y, a = min(1, max(0, (1 - sqrt(q)) * h))
            if a <= 0 { continue }
            let Z = sqrt(max(0, 1 - q)), lit = 1 / (1 + exp(-(X * lx + Z * lz) * 16))
            let v = min(1, surface[y * n + x]) * (0.09 + 0.95 * lit * (0.78 + 0.22 * Z)), i = (y * n + x) * 4
            for (k, t) in [245.0, 243, 250].enumerated() { px[i + k] = UInt8(min(255, max(0, v * t * a))) }
            px[i + 3] = UInt8(a * 255)
        } }
        guard let p = CGDataProvider(data: Data(px) as CFData) else { return nil }
        return CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4, space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    static var testAt: Date? = nil   // denetim için
    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, fw = CGFloat(W), t = Templates.now(), ink = UIColor.white, ud = UserDefaults.standard, cal = Calendar.current
        // karşılaştırmada saatteki kadranın çizildiği dakika kullanılır (FaceSame), ay ilerledi diye boşuna yüklenmez
        let now = testAt ?? cal.startOfDay(for: Date()).addingTimeInterval(Double(FaceSame.sunNow) * 60)
        let lat = (ud.object(forKey: "lat") as? Double) ?? 39.93, lon = (ud.object(forKey: "lon") as? Double) ?? 32.92
        let m = sky(now, lat, lon)
        let bg = FaceLook.ground() ?? {
            let b = Bitmap(W, H)
            for y in 0..<H {
                let k = CGFloat(y) / CGFloat(H)
                b.ctx.setFillColor(Draw.rgb(30 + 44 * k, 24 + 16 * k, 62 + 60 * k).cgColor); b.ctx.fillBox(CGRect(x: 0, y: y, width: W, height: 1))
            }
            return b
        }()
        let c = bg.ctx, violet = Draw.rgb(180, 140, 245), cy: CGFloat = 132, r = CGFloat(size) / 2
        // yıldızlar: yerleri hep aynı, yazıların ve ayın üstüne gelmez
        var seed: UInt32 = 77
        func rnd() -> CGFloat { seed = seed &* 1664525 &+ 1013904223; return CGFloat(seed >> 8) / CGFloat(1 << 24) }
        for _ in 0..<60 {
            let x = rnd() * fw, y = rnd() * 312, q = 0.6 + rnd() * 1.1, a = 0.3 + rnd() * 0.45
            if abs(x - 205) < 74 && y < 200 || abs(x - 205) < 130 && y > 205 && y < 290 || y < 104 && (x < 100 || x > 310) { continue }
            Draw.dot(c, x, y, q, q, UIColor(red: 0.78, green: 0.7, blue: 1, alpha: a))
        }
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(red: 0.7, green: 0.58, blue: 1, alpha: 0.28).cgColor, UIColor(red: 0.7, green: 0.58, blue: 1, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawRadialGradient(g, startCenter: CGPoint(x: 205, y: cy), startRadius: r - 4, endCenter: CGPoint(x: 205, y: cy), endRadius: r + 26, options: [])
        }
        if let d = disk(m.angle) { bg.draw(d, CGRect(x: 205 - r, y: cy - r, width: 2 * r, height: 2 * r)) }

        // köşe simgeleri
        c.setLineCap(.round); c.setLineJoin(.round)
        for x in [62, 348] as [CGFloat] { Draw.dot(c, x, 66, 34, 34, UIColor(red: 0.47, green: 0.36, blue: 0.78, alpha: 0.38)) }
        c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: 56, y: 47, width: 12, height: 12))
        c.move(to: CGPoint(x: 62, y: 59)); c.addLine(to: CGPoint(x: 62, y: 77)); c.strokePath()
        c.saveGState(); c.translateBy(x: 62, y: 78); c.scaleBy(x: 1, y: 0.5)
        c.addArc(center: .zero, radius: 15, startAngle: -0.75, endAngle: .pi + 0.75, clockwise: false); c.restoreGState(); c.strokePath()
        c.strokeEllipse(in: CGRect(x: 332.5, y: 50.5, width: 31, height: 31))
        c.setFillColor(ink.cgColor)
        c.move(to: CGPoint(x: 356, y: 58)); c.addLine(to: CGPoint(x: 351, y: 69)); c.addLine(to: CGPoint(x: 345, y: 63)); c.closePath(); c.fillPath()
        c.setLineWidth(1.6); c.move(to: CGPoint(x: 340, y: 74)); c.addLine(to: CGPoint(x: 345, y: 63)); c.addLine(to: CGPoint(x: 351, y: 69)); c.closePath(); c.strokePath()

        Draw.text(bg, phase(m.angle), FaceLook.sys(ofSize: 30, weight: .semibold), 205, 238, ink)
        let deg = Int(m.alt.rounded())
        Draw.text(bg, "%\(Int((m.lit * 100).rounded())) · \(deg < 0 ? "−" : "")\(abs(deg))°", FaceLook.sys(ofSize: 29, weight: .medium), 205, 278, Draw.rgb(170, 130, 240))

        // ayın yolu
        if let p = pass(now, lat, lon) {
            let A = min(p.rise - 330, -45), B = max(p.set + 150, 45), hy: CGFloat = 372
            func alt(_ k: Double) -> Double { sky(now.addingTimeInterval(k * 60), lat, lon).alt }
            let top = max(1, stride(from: p.rise, through: p.set, by: 10).map(alt).max() ?? 1)
            func X(_ k: Double) -> CGFloat { CGFloat((k - A) / (B - A)) * fw }
            func Y(_ k: Double) -> CGFloat { let v = alt(k) / top * 62; return hy - CGFloat(v > 0 ? v : 44 * tanh(v / 44)) }
            let line = stride(from: A, through: B, by: (B - A) / 205).map { CGPoint(x: X($0), y: Y($0)) }
            let hill = line.filter { $0.y <= hy }
            if let f = hill.first, let l = hill.last {
                c.move(to: CGPoint(x: f.x, y: hy)); hill.forEach { c.addLine(to: $0) }; c.addLine(to: CGPoint(x: l.x, y: hy)); c.closePath()
                c.setFillColor(UIColor(red: 0.55, green: 0.35, blue: 0.9, alpha: 0.3).cgColor); c.fillPath()
            }
            c.setFillColor(UIColor(red: 0.67, green: 0.55, blue: 0.92, alpha: 0.5).cgColor); c.fillBox(CGRect(x: 0, y: hy - 0.5, width: fw, height: 1))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(4); c.addLines(between: line); c.strokePath()
            Draw.dot(c, X(p.rise), hy, 6, 6, ink)
            let nx = X(0), ny = Y(0)
            Draw.dot(c, nx, ny, 20, 20, UIColor(white: 1, alpha: 0.18)); Draw.dot(c, nx, ny, 13, 13, UIColor(white: 1, alpha: 0.32)); Draw.dot(c, nx, ny, 8, 8, ink)
            func hm(_ k: Double) -> String { let q = cal.dateComponents([.hour, .minute], from: now.addingTimeInterval((k * 60 / 60).rounded() * 60)); return String(format: "%02d:%02d", q.hour ?? 0, q.minute ?? 0) }
            let f = FaceLook.sys(ofSize: 24, weight: .semibold), y: CGFloat = 458
            Renderer.drawText(bg, "DOĞUŞ", f, 34, y, violet); Renderer.drawText(bg, hm(p.rise), f, 34 + Renderer.advance(f, "DOĞUŞ "), y, ink)
            Renderer.drawText(bg, "BATIŞ", f, 376 - Renderer.advance(f, "BATIŞ"), y, violet)
            let b = hm(p.set); Renderer.drawText(bg, b, f, 376 - Renderer.advance(f, " BATIŞ") - Renderer.advance(f, b), y, ink)
        }

        var L = Renderer.Layout(bg: bg)
        let tf = FaceLook.sys(ofSize: 31, weight: .semibold), td = Draw.Digits(tf, ink), colon = 10, x0 = 205 - (4 * td.w + colon) / 2
        L.items.append(td.item(x0, 56, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(td.item(x0 + 2 * td.w + colon, 56, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", tf, CGFloat(x0 + 2 * td.w) + (CGFloat(colon) - Renderer.advance(tf, ":")) / 2, 55, ink)
        return L
    }
}
