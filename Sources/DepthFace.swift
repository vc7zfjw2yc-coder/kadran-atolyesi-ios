import CoreImage
import CoreVideo
import UIKit
import Vision

/// Saat fotoğraftaki nesnenin (araba, insan, kedi…) arkasından geçer. Nesneyi iPhone ayırır; bulunamazsa saat önde kalır.
/// Fotoğraf, nesnenin üstü rakamların alt kısmını örtecek biçimde kendiliğinden yerleşir. Yönetici: Ali Kıyak
enum DepthFace {
    static let name = "Fotoğraf arkası saat"

    // MARK: nesneyi ayırma
    struct Cut { let mask: CGImage; let box: CGRect }   // box: nesnenin kutusu, 0…1
    private static let lock = NSLock()
    private static var done: [String: Cut?] = [:], busy: Set<String> = []
    static var testMask: CGImage? = nil   // denetim için

    private static func key(_ im: CGImage) -> String {
        let n = 16, b = Bitmap(n, n)
        b.ctx.interpolationQuality = .low
        b.ctx.draw(im, in: CGRect(x: 0, y: 0, width: n, height: n))
        var h: UInt64 = 0xcbf29ce484222325
        for p in b.pixels() { h = (h ^ UInt64(p)) &* 0x100000001b3 }
        return "\(im.width)x\(im.height)-" + String(h, radix: 16)
    }
    /// Ana ekranda bekletmeden: sonuç hazır değilse nil döner, bulununca kadran yeniden çizilir
    static func cut(_ im: CGImage) -> Cut? {
        if let t = testMask { return Cut(mask: t, box: bounds(t) ?? .zero) }
        let k = key(im)
        lock.lock()
        if let c = done[k] { lock.unlock(); if Thread.isMainThread { note = c == nil ? missing : "" }; return c }
        let wait = busy.contains(k)
        if !wait { busy.insert(k) }
        lock.unlock()
        func work() -> Cut? {
            let c = find(im)
            lock.lock()
            if done.count > 6 { done.removeAll() }
            done.updateValue(c, forKey: k); busy.remove(k)
            lock.unlock()
            return c
        }
        guard Thread.isMainThread else {
            if !wait { return work() }
            // başka yerde aranıyor: gönderim nesnesiz çıkmasın diye beklenir
            for _ in 0..<100 {
                usleep(100_000)
                lock.lock(); let c = done[k]; lock.unlock()
                if let c = c { return c }
            }
            return nil
        }
        if !wait {
            note = "Fotoğraftaki nesne aranıyor…"
            DispatchQueue.global(qos: .userInitiated).async {
                let c = work()
                DispatchQueue.main.async { note = c == nil ? missing : ""; Model.shared.objectWillChange.send(); if c != nil { Model.shared.render() } }
            }
        }
        return nil
    }
    static func gray(_ px: [UInt8], _ w: Int, _ h: Int) -> CGImage? {
        guard let p = CGDataProvider(data: Data(px) as CFData) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    private static func bounds(_ px: [UInt8], _ w: Int, _ h: Int) -> (box: CGRect, area: Double)? {
        var x0 = w, x1 = -1, y0 = h, y1 = -1, n = 0
        for y in 0..<h {
            var row = 0
            for x in 0..<w where px[y * w + x] > 127 { row += 1; if x < x0 { x0 = x }; if x > x1 { x1 = x } }
            n += row
            // anten gibi ince uçlar nesnenin üstü sayılmaz
            if row > max(3, w / 40) { if y < y0 { y0 = y }; y1 = y }
        }
        guard x1 > x0, y1 > y0 else { return nil }
        return (CGRect(x: Double(x0) / Double(w), y: Double(y0) / Double(h), width: Double(x1 - x0 + 1) / Double(w), height: Double(y1 - y0 + 1) / Double(h)), Double(n) / Double(w * h))
    }
    private static func bounds(_ m: CGImage) -> CGRect? {
        let b = Bitmap(m.width, m.height)
        b.draw(m, CGRect(x: 0, y: 0, width: m.width, height: m.height))
        return bounds(b.pixels().map { UInt8($0 & 0xff) }, m.width, m.height)?.box
    }
    private static func find(_ im: CGImage) -> Cut? {
        guard #available(iOS 17.0, *) else { return nil }
        let k = min(1, 900 / CGFloat(max(im.width, im.height))), w = Int(CGFloat(im.width) * k), h = Int(CGFloat(im.height) * k)
        let b = Bitmap(w, h); b.draw(im, CGRect(x: 0, y: 0, width: w, height: h))
        let handler = VNImageRequestHandler(cgImage: b.cgImage), ask = VNGenerateForegroundInstanceMaskRequest()
        do {
            try handler.perform([ask])
            guard let o = ask.results?.first else { return nil }
            let pb = try o.generateScaledMaskForImage(forInstances: o.allInstances, from: handler)
            CVPixelBufferLockBaseAddress(pb, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
            guard let base = CVPixelBufferGetBaseAddress(pb), CVPixelBufferGetPixelFormatType(pb) == kCVPixelFormatType_OneComponent32Float else { return nil }
            let mw = CVPixelBufferGetWidth(pb), mh = CVPixelBufferGetHeight(pb), row = CVPixelBufferGetBytesPerRow(pb)
            var px = [UInt8](repeating: 0, count: mw * mh)
            for y in 0..<mh {
                let p = base.advanced(by: y * row).assumingMemoryBound(to: Float32.self)
                for x in 0..<mw { px[y * mw + x] = UInt8(max(0, min(1, p[x])) * 255) }
            }
            // çok küçük ya da bütün fotoğrafı kaplayan sonuç işe yaramaz
            guard let r = bounds(px, mw, mh), r.area > 0.03, r.area < 0.8, let m = gray(px, mw, mh) else { return nil }
            return Cut(mask: m, box: r.box)
        } catch { return nil }
    }

    // MARK: çizim
    /// Seçilen fotoğraf: kadranın kendi arka planı, yoksa "Fotoğraf seç" ile seçilen, o da yoksa Fotoğraf saati'ninki
    static func picture(_ s: Design) -> (CGImage, CGFloat)? {
        if let n = FaceLook.now, let pick = n.look.bg {
            guard pick == FaceLook.photo, let im = FaceLook.picture(n.template)?.cgImage else { return nil }
            return (im, CGFloat(min(0.8, max(0, n.look.dim ?? 0.35))))
        }
        if let im = Gallery.photo?.cgImage { return (im, 0) }
        if let t = Gallery.all.first(where: { $0.name == Gallery.photoTimeName })?.template, let im = FaceLook.picture(t)?.cgImage { return (im, 0) }
        return nil
    }

    /// Fotoğrafın üstünde kalan boşluk: üst kısmın bulanık yansıması, kenarı yumuşak
    private static func fill(_ bg: Bitmap, _ im: CGImage, _ r: CGRect) {
        let sw = 26, sh = 32, kx = CGFloat(sw) / CGFloat(bg.w), ky = CGFloat(sh) / CGFloat(bg.h)
        let s = Bitmap(sw, sh), q = CGRect(x: r.minX * kx, y: r.minY * ky, width: r.width * kx, height: r.height * ky)
        s.draw(im, q)
        s.ctx.saveGState()
        s.ctx.clip(to: CGRect(x: 0, y: 0, width: CGFloat(sw), height: q.minY + 0.5))
        s.ctx.translateBy(x: 0, y: 2 * q.minY); s.ctx.scaleBy(x: 1, y: -1)
        s.draw(im, q)
        s.ctx.restoreGState()
        let c = bg.ctx, end = r.minY + 34, all = CGRect(x: 0, y: 0, width: bg.w, height: bg.h)
        c.saveGState()
        c.clip(to: CGRect(x: 0, y: 0, width: CGFloat(bg.w), height: end))
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        // küçük resim büyürken kareli değil yumuşak görünsün
        let ci = CIImage(cgImage: s.cgImage).clampedToExtent().applyingGaussianBlur(sigma: 1.6).samplingLinear()
            .transformed(by: CGAffineTransform(scaleX: CGFloat(bg.w) / CGFloat(sw), y: CGFloat(bg.h) / CGFloat(sh)))
        bg.draw(CIContext().createCGImage(ci, from: all) ?? s.cgImage, all)
        c.setBlendMode(.destinationIn)
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 1).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: r.minY), end: CGPoint(x: 0, y: end), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        c.endTransparencyLayer()
        c.restoreGState()
    }

    /// Kadran sayfasında gösterilen kısa bilgi
    private(set) static var note = ""
    /// Seçili kadranın altındaki satır
    static func line(_ t: Int) -> String? {
        guard !note.isEmpty, let n = Gallery.name(t) else { return nil }
        return n == name ? note : n == OwnPicFace.name ? (note == missing ? "Resimde ayrılacak bir şey bulunamadı, resim bütün hâliyle kondu." : note) : nil
    }
    private static let missing = "Bu fotoğrafta öne çıkan bir şey bulunamadı, saat önde kalır."

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, fw = CGFloat(W), fh = CGFloat(H), t = Templates.now(), ink = UIColor.white
        // büyük saat: kenarlara değmeyen en büyük boy
        var z: CGFloat = 142, big = Draw.Digits(FaceLook.sys(ofSize: z, weight: .bold), ink)
        while z > 90, 4 * big.w + 38 > 398 { z -= 2; big = Draw.Digits(FaceLook.sys(ofSize: z, weight: .bold), ink) }
        let cap = CGFloat(big.up - 4), colon = 38
        var yb = 238
        let bg: Bitmap
        var place: CGRect? = nil, cutOut: Cut? = nil, source: CGImage? = nil, dim: CGFloat = 0
        if let (im, d) = picture(s) {
            source = im; dim = d
            let pw = CGFloat(im.width), ph = CGFloat(im.height), cover = max(fw / pw, fh / ph)
            var k = cover, x = (fw - pw * k) / 2, y = (fh - ph * k) / 2
            if let c = cut(im), c.box.width > 0 {
                // yakından çekilmiş insan gibi yüksek nesne: hiç büyütme, saati biraz yukarı al ki yüz sığsın
                let tall = c.box.height * ph * cover > fh - 211
                if tall { yb = 200 }
                let top = c.box.minY * ph, wide = c.box.width * pw, goal = CGFloat(yb) - cap * 0.27
                // nesne ekranın enine otursun; üstte yer yoksa büyütmek yerine fotoğraf aşağı kayar (yüz kesilmesin)
                k = min(max(cover, tall ? 0 : 0.92 * fw / wide, (fh - goal) / max(1, ph - top)), cover * 2.6)
                // nesne fotoğrafın üst kenarına yakınsa fotoğraf aşağı kayar, üstte kalan yer kendi renkleriyle dolar
                y = max(fh - ph * k, goal - top * k)
                x = min(0, max(fw - pw * k, fw / 2 - c.box.midX * pw * k))
                yb = Int(min(400, max(168, y + top * k + cap * 0.27)).rounded())
                cutOut = c
            }
            let r = CGRect(x: x, y: y, width: pw * k, height: ph * k)
            place = r
            bg = Bitmap(W, H)
            bg.draw(im, r)
            if y > 0.5 { fill(bg, im, r) }
        } else {
            bg = FaceLook.ground() ?? {
                let b = Bitmap(W, H)
                b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
                return b
            }()
            if FaceLook.now?.look.bg == nil {
                Gallery.symAny(bg, ["photo"], 44, Draw.rgb(150, 160, 178), cx: fw / 2, cy: 330)
                Draw.text(bg, "Fotoğraf seç", FaceLook.sys(ofSize: 24, weight: .medium), fw / 2, 392, Draw.rgb(150, 160, 178))
            }
        }
        let c = bg.ctx
        func shade(_ c: CGContext) {
            if dim > 0 { c.setFillColor(UIColor(white: 0, alpha: dim).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H)) }
        }
        shade(c)
        // açık gökyüzünde beyaz yazı okunsun
        if place != nil, let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 0.34).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: CGFloat(yb)), options: [])
        }
        var L = Renderer.Layout(bg: bg)

        // gün: "ÇAR 30" ortada, saatin üstünde
        let df = FaceLook.sys(ofSize: 27, weight: .semibold), dd = Draw.Digits(df, ink), wd = Draw.words(Renderer.days, df, ink, align: 1)
        let sp = Int(Renderer.advance(df, " ")), n = t.day > 9 ? 2 : 1, ww = Int(Renderer.advance(df, Renderer.days[t.dow]))
        let dx = W / 2 - (ww + sp + n * dd.w) / 2, base = max(50, yb - Int(cap) - 40)
        L.items.append(Renderer.Item(5, wd.imgs, dx + ww - wd.w + 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(dx + ww + sp, base, DataType.day, Align.left, t.day))

        let x0 = W / 2 - (4 * big.w + colon) / 2
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.24, 0.72] as [CGFloat] { Draw.dot(c, fw / 2, CGFloat(yb) - cap * q, 9, 9, ink) }

        // nesne yeniden, saatin üstüne: yalnız rakamların üstüne gelen parçası ayrı resim olur
        if let cu = cutOut, let r = place, let im = source {
            let f = Bitmap(W, H), g = f.ctx
            g.saveGState()
            g.translateBy(x: r.minX, y: r.maxY); g.scaleBy(x: 1, y: -1)
            let full = CGRect(x: 0, y: 0, width: r.width, height: r.height)
            g.clip(to: full, mask: cu.mask); g.draw(im, in: full)
            g.restoreGState()
            if dim > 0 { g.saveGState(); g.setBlendMode(.sourceAtop); shade(g); g.restoreGState() }
            let y0 = yb - big.up, hh = min(H - y0, big.h), px = f.pixels()
            var hit = 0, x1 = W, x2 = -1, y1 = H, y2 = -1
            for y in y0..<(y0 + hh) { for x in max(0, x0)..<min(W, x0 + 4 * big.w + colon) where px[y * W + x] >> 24 > 20 {
                hit += 1; x1 = min(x1, x); x2 = max(x2, x); y1 = min(y1, y); y2 = max(y2, y)
            } }
            // saatin yarısından çoğu örtülecekse okunmaz: saat önde kalır
            if hit > 0, Double(hit) < 0.5 * Double(hh * (4 * big.w + colon)) {
                bg.draw(f, 0, 0)   // iki nokta zeminde olduğu için nesne orada da önde
                let it = Renderer.Item(4, [Gallery.crop(f, CGRect(x: x1, y: y1, width: x2 - x1 + 1, height: y2 - y1 + 1))], x1, y1)
                it.tag = "sabit_on"
                L.items.append(it)
            }
        }
        return L
    }
}
