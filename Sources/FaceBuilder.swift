import Foundation

/// Kieslect KS Pro (KIE OS) mağaza kadranı dosya formatını üretir.
/// Dosya: [başlık 20B][önizleme 200x244][resim tablosu][resimler][ayar (protobuf)][imza 62B]
/// Ayarın haritası (17.12.2026, saatte tek tek denendi; n: sayı, m: mesaj): kadran {1 öğeler, 4 n, 5 tür, 6 n}. Öğe türleri:
/// 3 {1 m, 2 m, 3-5 n}, 4 resim {1 no, 2 yer, 3 n}, 5 liste, 6 sayı, 8 ibre, 9 {1 n (0-255), 2 {x, y, en, boy}, 3 n} görünmez,
/// 10 {1 n, 2 m, 3 m, 4-8 n}, 11 {1 m, 2 m, 3-7 n}. Dokununca uygulama açma arandı (9. tür 0-255, resmin 3. alanı 1-60): saat cevap vermiyor.
/// Yönetici: Ali Kıyak
struct FaceImage {
    let w: Int
    let h: Int
    /// ARGB (alfa çarpılmamış), satır satır
    let argb: [UInt32]
    let alpha: Bool
    /// 0: titreşim yok, 1: satır bazlı (dosya küçük kalır)
    var dither = 1
    /// true: sıkıştırmasız (format 5) — saatin döndürdüğü ibreler için
    var raw = false
}

enum DataType {
    static let steps = 0, kcal = 1, heart = 2, battery = 9, hour = 12, minute = 13, day = 17, month = 51, weekday = 52
    static let handHour = 150, handMinute = 153, handSecond = 154
}

enum Align {
    static let left = 0, center = 1, right = 2
}

final class FaceBuilder {
    static let W = 410, H = 502, PW = 200, PH = 244

    private struct Element {
        var kind: Int          // 4 sabit, 5 liste, 6 sayı
        var ids: [Int]
        var x: Int, y: Int
        var dataType = 0, dw = 0, dh = 0, align = 0
        var px = 0, py = 0, radius = 0
        var minusId = 0
    }

    private var images: [[UInt8]] = []
    var imageCount: Int { images.count }
    static var lastImageCount = 0
    private var seen: [[UInt8]: Int] = [:]   // aynı resim bir kez yazılır (ör. pil simgesinin aynı görünen halleri)
    private var elements: [Element] = []
    private var preview: [UInt8]?
    /// Kadran türü işareti (orijinallerde hep 1). Daima açık ekran denemesi için değiştirilebilir
    var kind = 1
    var faceNumber = 901

    func setPreview(_ img: FaceImage) { preview = FaceBuilder.encode(img) }

    @discardableResult
    func addImage(_ img: FaceImage) -> Int {
        let e = FaceBuilder.encode(img)
        if let id = seen[e] { return id }
        images.append(e)
        seen[e] = images.count
        FaceBuilder.lastImageCount = images.count
        return images.count
    }

    func addStatic(_ id: Int, _ x: Int, _ y: Int) {
        elements.append(Element(kind: 4, ids: [id], x: x, y: y))
    }

    /// Saatin döndürdüğü ibre: resim yukarı bakar, (px,py) resim içindeki dönme noktası, (cx,cy) ekran merkezi
    func addHand(_ id: Int, _ cx: Int, _ cy: Int, _ px: Int, _ py: Int, _ imgH: Int, _ type: Int) {
        var e = Element(kind: 8, ids: [id], x: cx, y: cy, dataType: type)
        e.px = px; e.py = py; e.radius = max(py, imgH - py)
        elements.append(e)
    }

    func addList(_ ids: [Int], _ x: Int, _ y: Int, _ type: Int) {
        elements.append(Element(kind: 5, ids: ids, x: x, y: y, dataType: type))
    }

    func addNumber(_ ids: [Int], _ x: Int, _ y: Int, _ type: Int, _ dw: Int, _ dh: Int, _ align: Int = Align.left, minusId: Int = 0) {
        var e = Element(kind: 6, ids: ids, x: x, y: y, dataType: type, dw: dw, dh: dh, align: align)
        e.minusId = minusId
        elements.append(e)
    }

    // MARK: - RLE kodlama

    static let bayer: [Int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    /// Pikseli RGB565 (+alfa) değerine çevirir: alt 16 bit renk, üst 8 bit alfa
    /// Satır bazlı eşik: aynı satırdaki aynı renkler aynı kalır, RLE sıkıştırması bozulmaz
    static let rowsT: [Int] = [0, 8, 4, 12, 2, 10, 6, 14]

    static func pixel(_ argb: UInt32, _ alpha: Bool, _ x: Int, _ y: Int, _ dither: Int) -> UInt32 {
        let a = Int((argb >> 24) & 0xff)
        var r = Int((argb >> 16) & 0xff), g = Int((argb >> 8) & 0xff), b = Int(argb & 0xff)
        if alpha && a == 0 { r = 0; g = 0; b = 0 }
        let t = dither == 0 ? 8 : rowsT[y & 7]
        let r5 = min(31, (r + t / 2) >> 3), g6 = min(63, (g + t / 4) >> 2), b5 = min(31, (b + t / 2) >> 3)
        let c = (r5 << 11) | (g6 << 5) | b5
        return UInt32(c) | (alpha ? UInt32(a) << 16 : 0)
    }

    private static func put(_ r: inout [UInt8], _ p: UInt32, _ alpha: Bool) {
        r.append(UInt8((p >> 8) & 0xff)); r.append(UInt8(p & 0xff))
        if alpha { r.append(UInt8((p >> 16) & 0xff)) }
    }

    static func encode(_ img: FaceImage) -> [UInt8] {
        if img.raw {
            var o: [UInt8] = []
            u32(&o, 5 | ((img.w & 0x7ff) << 10) | ((img.h & 0x7ff) << 21))
            for y in 0..<img.h {
                for x in 0..<img.w { put(&o, pixel(img.argb[y * img.w + x], true, x, y, 0), true) }
            }
            return o
        }
        let fmt = img.alpha ? 25 : 24
        var rows: [UInt8] = []
        var lens: [Int] = []
        rows.reserveCapacity(img.w * img.h)
        var px = [UInt32](repeating: 0, count: img.w)
        for y in 0..<img.h {
            for x in 0..<img.w { px[x] = pixel(img.argb[y * img.w + x], img.alpha, x, y, img.dither) }
            var r: [UInt8] = []
            var x = 0
            while x < img.w {
                var run = 1
                while x + run < img.w && px[x + run] == px[x] { run += 1 }
                if run >= 3 || (x + run == img.w && run >= 2) {
                    writeRun(&r, run)
                    put(&r, px[x], img.alpha)
                    x += run
                } else {
                    let s = x
                    var n = 0
                    while x < img.w && n < 255 {
                        var k = 1
                        while x + k < img.w && k < 3 && px[x + k] == px[x] { k += 1 }
                        if k >= 3 { break }
                        x += 1; n += 1
                    }
                    r.append(0); r.append(UInt8(n))
                    for i in s..<(s + n) { put(&r, px[i], img.alpha) }
                }
            }
            lens.append(r.count)
            rows.append(contentsOf: r)
        }
        var o: [UInt8] = []
        u32(&o, (fmt & 0x3ff) | ((img.w & 0x7ff) << 10) | ((img.h & 0x7ff) << 21))
        for l in lens { u16(&o, l) }
        o.append(contentsOf: rows)
        return o
    }

    static var tam255 = 0, uzun = 0
    private static func writeRun(_ r: inout [UInt8], _ count: Int) {
        if count % 255 == 0 { tam255 += 1 }
        if count > 255 { uzun += 1 }
        var n = count
        if n < 255 {
            r.append(UInt8(n))
        } else {
            r.append(255); n -= 255
            while n >= 255 { r.append(255); n -= 255 }
            r.append(UInt8(n))
        }
    }

    // MARK: - protobuf ayar

    private func config() -> [UInt8] {
        var cfg: [UInt8] = []
        for e in elements {
            var inner: [UInt8] = []
            switch e.kind {
            case 4:
                FaceBuilder.pbVarint(&inner, 1, e.ids[0])
                FaceBuilder.pbBytes(&inner, 2, FaceBuilder.pos(e.x, e.y))
            case 8:
                FaceBuilder.pbVarint(&inner, 1, e.ids[0])
                var r: [UInt8] = []
                let rx = e.x - e.radius, ry = e.y - e.radius
                if rx != 0 { FaceBuilder.pbVarint(&r, 1, rx) }
                if ry != 0 { FaceBuilder.pbVarint(&r, 2, ry) }
                FaceBuilder.pbVarint(&r, 3, 2 * e.radius)
                FaceBuilder.pbVarint(&r, 4, 2 * e.radius)
                FaceBuilder.pbBytes(&inner, 2, r)
                FaceBuilder.pbBytes(&inner, 3, FaceBuilder.pos(e.px, e.py))
                FaceBuilder.pbVarint(&inner, 5, 360)
                FaceBuilder.pbVarint(&inner, 6, e.dataType)
            case 5:
                FaceBuilder.pbBytes(&inner, 1, e.ids.map { UInt8($0 & 0xff) })
                FaceBuilder.pbBytes(&inner, 2, FaceBuilder.pos(e.x, e.y))
                FaceBuilder.pbVarint(&inner, 3, e.dataType)
            default:
                FaceBuilder.pbBytes(&inner, 1, e.ids.map { UInt8($0 & 0xff) })
                FaceBuilder.pbBytes(&inner, 3, FaceBuilder.pos(e.x, e.y))
                if e.align != 0 { FaceBuilder.pbVarint(&inner, 4, e.align) }
                if e.dataType != 0 { FaceBuilder.pbVarint(&inner, 5, e.dataType) }
                if e.minusId != 0 { FaceBuilder.pbVarint(&inner, 6, e.minusId) }
                FaceBuilder.pbVarint(&inner, 21, e.dw)
                FaceBuilder.pbVarint(&inner, 22, e.dh)
                FaceBuilder.pbVarint(&inner, 23, 25)
            }
            var wrap: [UInt8] = []
            FaceBuilder.pbBytes(&wrap, e.kind, inner)
            FaceBuilder.pbBytes(&cfg, 1, wrap)
        }
        FaceBuilder.pbVarint(&cfg, 5, kind)
        return cfg
    }

    private static func pos(_ x: Int, _ y: Int) -> [UInt8] {
        var p: [UInt8] = []
        if x != 0 { pbVarint(&p, 1, x) }
        if y != 0 { pbVarint(&p, 2, y) }
        return p
    }

    static func varint(_ o: inout [UInt8], _ value: Int) {
        var v = UInt32(truncatingIfNeeded: value)
        while v & ~0x7f != 0 { o.append(UInt8((v & 0x7f) | 0x80)); v >>= 7 }
        o.append(UInt8(v))
    }
    static func pbVarint(_ o: inout [UInt8], _ field: Int, _ v: Int) { varint(&o, field << 3); varint(&o, v) }
    static func pbBytes(_ o: inout [UInt8], _ field: Int, _ b: [UInt8]) {
        varint(&o, (field << 3) | 2); varint(&o, b.count); o.append(contentsOf: b)
    }

    // MARK: - dosya

    /// Kontrol için: dosyaya yazılan sayı öğelerinin resim numaraları (tür, x, y, numaralar)
    static var lastNumbers: [(type: Int, x: Int, y: Int, ids: [Int])] = []

    func build() -> Data {
        FaceBuilder.lastNumbers = elements.filter { $0.kind == 6 }.map { (type: $0.dataType, x: $0.x, y: $0.y, ids: $0.ids) }
        let prev = preview ?? []
        let n = images.count
        let A = 20 + prev.count, B = 4 * n
        var table: [UInt8] = []
        var off = B
        for im in images { FaceBuilder.u32(&table, off); off += im.count }
        let C = A + off
        let cfg = config()
        var o: [UInt8] = []
        o.reserveCapacity(C + cfg.count + 62)
        FaceBuilder.u32(&o, 20); FaceBuilder.u32(&o, A); FaceBuilder.u32(&o, B); FaceBuilder.u32(&o, C); FaceBuilder.u32(&o, cfg.count)
        o.append(contentsOf: prev)
        o.append(contentsOf: table)
        for im in images { o.append(contentsOf: im) }
        o.append(contentsOf: cfg)
        o.append(contentsOf: trailer())
        return Data(o)
    }

    private func trailer() -> [UInt8] {
        var o: [UInt8] = []
        let num = String(format: "%03d", faceNumber % 1000)
        o.append(contentsOf: Array("ID".utf8)); FaceBuilder.u32(&o, 10000 + faceNumber % 1000)
        o.append(contentsOf: Array("VN".utf8)); o.append(0); o.append(1)
        o.append(contentsOf: Array("EN".utf8)); FaceBuilder.fixed(&o, "KW311WF" + num, 20)
        o.append(contentsOf: Array("CN".utf8)); FaceBuilder.fixed(&o, "WF" + num, 20)
        o.append(contentsOf: Array("UCPDOLWF".utf8))
        return o
    }

    private static func fixed(_ o: inout [UInt8], _ s: String, _ len: Int) {
        let b = Array(s.utf8)
        for i in 0..<len { o.append(i < b.count ? b[i] : 0) }
    }

    /// Saatin dosyayı doğrulamak için beklediği kimlik: CRC16-CCITT (başlangıç 0xFFFF)
    static func crc16(_ d: Data) -> Int {
        var crc: UInt16 = 0xFFFF
        for b in d {
            crc ^= UInt16(b) << 8
            for _ in 0..<8 { crc = (crc & 0x8000) != 0 ? (crc << 1) ^ 0x1021 : crc << 1 }
        }
        return Int(crc)
    }

    static func u32(_ o: inout [UInt8], _ v: Int) {
        o.append(UInt8(v & 0xff)); o.append(UInt8((v >> 8) & 0xff)); o.append(UInt8((v >> 16) & 0xff)); o.append(UInt8((v >> 24) & 0xff))
    }
    static func u16(_ o: inout [UInt8], _ v: Int) { o.append(UInt8(v & 0xff)); o.append(UInt8((v >> 8) & 0xff)) }
}
