import UIKit

/// Hava kadranlarında pil göstergesi azalınca kırmızı olur. Saat yüzdeyi 10'a yuvarlayıp 11 kareden birini seçer:
/// ilk üç kare (yaklaşık %25'in altı) kırmızıya boyanır, öğe sayısı değişmez. Yönetici: Ali Kıyak
enum BatteryRed {
    static func apply(_ L: Renderer.Layout, _ s: Design) {
        guard let t = Gallery.all.first(where: { $0.template == s.template }), GalleryGroup.place(t).group == .wx else { return }
        for it in L.items where it.kind == 5 && it.type == Templates.gaugeBattery && !it.batIcon && it.imgs.count == 11 {
            it.imgs = low(it.imgs)
        }
    }

    private static func parts(_ v: UInt32) -> [Int] { [Int((v >> 24) & 0xff), Int((v >> 16) & 0xff), Int((v >> 8) & 0xff), Int(v & 0xff)] }

    static func low(_ imgs: [Bitmap]) -> [Bitmap] {
        let empty = imgs[0].pixels(), two = imgs[2].pixels()
        guard empty.count == two.count, imgs[1].w == imgs[2].w else { return imgs }
        // dolgunun rengi: boş kareden en çok ayrılan piksel
        var fill = [0, 0, 0, 0], most = 0
        for i in 0..<two.count where two[i] != empty[i] {
            let d = diff(two[i], empty[i])
            if d > most { most = d; fill = parts(two[i]) }
        }
        guard most > 60 else { return imgs }
        if fill[1] > 215 && fill[2] < 95 && fill[3] < 95 { return imgs }   // zaten kırmızı
        var made: [ObjectIdentifier: Bitmap] = [:]
        func red(_ b: Bitmap) -> Bitmap {
            let key = ObjectIdentifier(b)
            if let r = made[key] { return r }
            let p = b.pixels()
            guard p.count == empty.count else { return b }
            let o = Bitmap(b.w, b.h)
            guard let data = o.ctx.data else { return b }
            let q = data.bindMemory(to: UInt32.self, capacity: p.count)
            var hit = false
            for i in 0..<p.count {
                let a = parts(p[i]), z = parts(empty[i])
                var cov = Double(min(1000, diff(p[i], empty[i]) * 1250 / most)) / 1000
                // boş karede de duran dolgu rengi (göstergenin ucundaki nokta); soluk iz saydam olduğu için dışarıda kalır
                if a[0] >= 170, abs(a[1] - fill[1]) + abs(a[2] - fill[2]) + abs(a[3] - fill[3]) < 60 { cov = max(cov, Double(a[0]) / 255) }
                if cov > 0 { hit = true }
                let za = Double(z[0]) / 255
                let alpha = 255 * (za * (1 - cov) + cov)
                func ch(_ base: Int, _ to: Double) -> UInt32 { UInt32(max(0, min(alpha, Double(base) * za * (1 - cov) + to * cov))) }
                let r = ch(z[1], 255), g = ch(z[2], 69), bl = ch(z[3], 58)
                q[i] = (UInt32(max(0, min(255, alpha))) << 24) | (r << 16) | (g << 8) | bl
            }
            let out = hit ? o : b
            made[key] = out
            return out
        }
        var r = imgs
        for i in 0...2 { r[i] = red(imgs[i]) }
        return r
    }

    /// Saydamlığı hesaba katan renk farkı
    private static func diff(_ x: UInt32, _ y: UInt32) -> Int {
        let a = parts(x), b = parts(y)
        var d = abs(a[0] - b[0])
        for k in 1...3 { d += abs(a[k] * a[0] / 255 - b[k] * b[0] / 255) }
        return d
    }
}
