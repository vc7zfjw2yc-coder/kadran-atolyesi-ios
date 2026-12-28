import SwiftUI

/// Pilin her %10'u kaç saat gidiyor. Saatin pil ölçümü düzgün inmiyor (Ali: 60'tan sonra birden 45'e düşüyor, sonra yavaşlıyor);
/// son 30 günün okumalarından harita çıkar, kalan süre buna göre hesaplanır. Design: Ali Kıyak
enum BatteryCurve {
    struct Band: Identifiable { let id: Int; let points: Double, hours: Double
        /// id: aralığın üstü (100, 90 … 10)
        var ready: Bool { points >= 8 && hours > 0 }
        var per10: Double { points > 0 ? hours / points * 10 : 0 }
    }
    /// Okunamayan en uzun aralık
    private static let gap: Double = 4 * 3600

    static func bands(_ a: [BatterySample]) -> [Band] {
        var hrs = [Double](repeating: 0, count: 11), pts = [Double](repeating: 0, count: 11)
        if a.count > 1 {
            for i in 1..<a.count {
                let x = a[i - 1], y = a[i], dt = y.t.timeIntervalSince(x.t)
                guard dt > 0, dt <= gap, y.v <= x.v, x.v > 0, x.v <= 100, y.v >= 0 else { continue }
                if x.v == y.v {
                    if x.v >= 100 { continue }   // şarjda dolu bekliyor olabilir
                    hrs[(x.v + 9) / 10] += dt / 3600
                    continue
                }
                let one = dt / 3600 / Double(x.v - y.v)
                for p in (y.v + 1)...x.v { hrs[(p + 9) / 10] += one; pts[(p + 9) / 10] += 1 }
            }
        }
        return (1...10).reversed().map { Band(id: $0 * 10, points: pts[$0], hours: hrs[$0]) }
    }
    /// v'den bitene kadar geçecek süre (saat). Bilinmeyen aralıklar ortalamayla; harita için en az dört aralık gerekir
    static func hours(_ a: [BatterySample], from v: Int) -> Double? {
        let b = bands(a), ok = b.filter { $0.ready }
        guard ok.count >= 4, v > 0 else { return nil }
        return span(b, from: min(100, v), to: 0) * pace(a, b)
    }
    private static func span(_ b: [Band], from v: Int, to e: Int) -> Double {
        let ok = b.filter { $0.ready }, avg = ok.reduce(0) { $0 + $1.hours } / max(1, ok.reduce(0) { $0 + $1.points })
        guard v > e else { return 0 }
        return ((e + 1)...v).reduce(0.0) { (s: Double, p: Int) -> Double in
            guard let k = b.first(where: { $0.id == (p + 9) / 10 * 10 }), k.ready else { return s + avg }
            return s + k.per10 / 10
        }
    }
    /// Bu kullanım haritaya göre ne kadar yavaş ya da hızlı (1: aynı). Son şarjdan beri en az %15 düştüyse bakılır
    private static func pace(_ a: [BatterySample], _ b: [Band]) -> Double {
        let from = BatteryLog.lastCharge(a)?.t ?? a.first?.t ?? Date(), seg = a.filter { $0.t >= from }
        guard let f = seg.first, let l = seg.last, f.v - l.v >= 15 else { return 1 }
        let want = span(b, from: f.v, to: l.v), real = l.t.timeIntervalSince(f.t) / 3600
        return want > 0 ? min(1.5, max(0.65, real / want)) : 1
    }
    static func text(_ h: Double) -> String {
        if h < 1 { return "\(max(5, Int((h * 60 / 5).rounded()) * 5)) dk" }
        let r = (h * 2).rounded() / 2
        return (r == r.rounded() ? "\(Int(r))" : String(format: "%.1f", r).replacingOccurrences(of: ".", with: ",")) + " saat"
    }
}

/// Saat pili sayfasındaki kart
struct BatteryCurveCard: View {
    let samples: [BatterySample]
    let level: Int
    private let acc = Color(red: 0.49, green: 0.4, blue: 1), hot = Color(red: 1, green: 0.46, blue: 0.4)

    var body: some View {
        let list = BatteryCurve.bands(samples), ok = list.filter { $0.ready }, top = ok.map { $0.per10 }.max() ?? 1, fast = ok.min { $0.per10 < $1.per10 }
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) { Image(systemName: "speedometer").foregroundColor(acc); Text("Pil hangi aralıkta hızlı düşüyor?").font(.headline).fixedSize(horizontal: false, vertical: true) }
            if ok.count < 4 {
                Text("Henüz yeterli kayıt yok. Saat bir iki kez dolup boşalınca burada görünür.").font(.footnote).foregroundColor(.gray).padding(.top, 10)
            } else {
                if let f = fast {
                    Text("En hızlı: \(f.id) - \(f.id - 10) arası").font(.title3.weight(.semibold)).padding(.top, 12)
                    Text("Bu %10 ortalama \(BatteryCurve.text(f.per10)) gidiyor.").font(.subheadline).foregroundColor(.gray).padding(.top, 2)
                }
                VStack(spacing: 11) { ForEach(list) { b in row(b, top, b.id == fast?.id) } }.padding(.top, 14)
                Text("Çubuk uzunsa pil o aralıkta daha uzun gidiyor. Son 30 günün ortalamasıdır; kalan süre de buna göre hesaplanır.").font(.caption).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true).padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14).background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
    }
    private func row(_ b: BatteryCurve.Band, _ top: Double, _ hotOne: Bool) -> some View {
        let here = level > b.id - 10 && level <= b.id
        return HStack(spacing: 10) {
            Text("\(b.id) - \(b.id - 10)").font(.subheadline.weight(here ? .bold : .regular)).foregroundColor(here ? acc : .uiInk).monospacedDigit().frame(width: 72, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.tone(0.2))
                    if b.ready { Capsule().fill(hotOne ? hot : acc).frame(width: max(10, g.size.width * CGFloat(b.per10 / max(0.01, top)))) }
                }
            }.frame(height: 10)
            Text(b.ready ? BatteryCurve.text(b.per10) : "kayıt az").font(.subheadline.weight(b.ready ? .semibold : .regular)).foregroundColor(b.ready ? .uiInk : .gray).frame(width: 78, alignment: .trailing)
        }
    }
}
