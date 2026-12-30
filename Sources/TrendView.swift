import Charts
import SwiftUI
import UserNotifications

/// Dinlenme nabzı: günün en düşük çeyrek ölçümlerinin ortalaması. Üç gün üst üste her zamankinden yüksekse bir kez haber verir. Teşhis değildir.
/// Yönetici: Ali Kıyak
enum RestHeart {
    private static var ud: UserDefaults { .standard }
    static let need = 7, rise = 5
    static var tells: Bool { ud.object(forKey: "restOn") as? Bool ?? true }
    static func of(_ bpm: [Int]) -> Int? {
        let a = bpm.sorted()
        guard a.count >= 8 else { return nil }
        let n = max(3, a.count / 4)
        return Int((Double(a.prefix(n).reduce(0, +)) / Double(n)).rounded())
    }
    struct State: Equatable { var usual: Int, last: [Int]
        var mean: Int { Int((Double(last.reduce(0, +)) / Double(max(1, last.count))).rounded()) }
        var high: Bool { last.count == 3 && last.allSatisfy { $0 >= usual + rise - 1 } && mean >= usual + rise }
    }
    /// Bugün bitmediği için sayılmaz. usual: önceki en çok 21 günün ortancası
    static func state(_ all: [DayRec], now: Date = Date()) -> State? {
        let cal = Calendar.current, today = cal.startOfDay(for: now)
        let a = all.filter { $0.day < today && ($0.rest ?? 0) > 0 && today.timeIntervalSince($0.day) < 40 * 86400 }.sorted { $0.day < $1.day }
        guard a.count >= need + 3 else { return nil }
        let last = Array(a.suffix(3)), old = a.dropLast(3).suffix(21).compactMap { $0.rest }.sorted()
        // son üç kayıt gerçekten son günlerden olsun
        guard let f = last.first, today.timeIntervalSince(f.day) < 5.5 * 86400 else { return nil }
        return State(usual: old[old.count / 2], last: last.compactMap { $0.rest })
    }
    static func check() {
        guard tells, let s = state(DayLog.all), s.high, Date().timeIntervalSince(ud.object(forKey: "restAt") as? Date ?? .distantPast) > 7 * 86400 else { return }
        ud.set(Date(), forKey: "restAt")
        let t = "Dinlenme nabzın yüksek", b = "Son 3 gün ortalama \(s.mean), her zamanki \(s.usual). Yorgunluk, az uyku ya da hastalık yapabilir."
        if WatchDirect.covers("dinlenme") { Smart.notify("dinlenme", t, b, at: nil) } else {
            let n = UNMutableNotificationContent(); n.title = t; n.body = b; n.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "dinlenme", content: n, trigger: nil))
        }
    }
}

/// Uykunun ertesi güne etkisi: az ve çok uyunan günlerin adım ve nabız ortalaması
enum SleepDay {
    struct Side: Equatable { var days: Int, steps: Int, bpm: Int }
    struct Result: Equatable { var split: Int, less: Side, more: Side }
    static func make(_ all: [DayRec], now: Date = Date()) -> Result? {
        let today = Calendar.current.startOfDay(for: now)
        let a = all.filter { $0.day < today && today.timeIntervalSince($0.day) < 61 * 86400 && $0.sleep >= 120 && $0.steps > 0 }
        guard a.count >= 8 else { return nil }
        let split = Int((Double(a.reduce(0) { $0 + $1.sleep }) / Double(a.count)).rounded())
        func side(_ x: [DayRec]) -> Side {
            let b = x.map { $0.bpm }.filter { $0 > 0 }
            return Side(days: x.count, steps: x.reduce(0) { $0 + $1.steps } / max(1, x.count), bpm: b.isEmpty ? 0 : Int((Double(b.reduce(0, +)) / Double(b.count)).rounded()))
        }
        let l = side(a.filter { $0.sleep < split }), m = side(a.filter { $0.sleep >= split })
        return l.days >= 3 && m.days >= 3 ? Result(split: split, less: l, more: m) : nil
    }
    static func text(_ r: Result) -> String {
        let d = r.more.steps - r.less.steps, n = abs(d), p = r.less.bpm > 0 && r.more.bpm > 0 ? r.less.bpm - r.more.bpm : 0
        var t = n * 100 < max(r.more.steps, r.less.steps) * 8 ? "Uykun adımını belirgin değiştirmiyor." : "Az uyuduğun günlerde \(HealthUI.fmt(n)) adım \(d > 0 ? "az" : "fazla") atıyorsun."
        if abs(p) >= 2 { t += " Nabzın da ortalama \(abs(p)) \(p > 0 ? "yüksek" : "düşük")." }
        return t
    }
}

struct TrendView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var all: [DayRec] = []
    @AppStorage("restOn") private var tells = true
    init() {}
    private struct Dot: Identifiable { let id: Date; let v: Int }
    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 12, content: v).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
    }
    private func hours(_ m: Int) -> String { "\(m / 60) sa \(m % 60) dk" }
    private var heart: some View {
        let from = Calendar.current.startOfDay(for: Date()).addingTimeInterval(-29 * 86400)
        let dots = all.filter { $0.day >= from && ($0.rest ?? 0) > 0 }.map { Dot(id: $0.day, v: $0.rest ?? 0) }, s = RestHeart.state(all)
        let lo = (dots.map { $0.v }.min() ?? 50) - 4, hi = (dots.map { $0.v }.max() ?? 70) + 4
        return box {
            Text("Dinlenme nabzı").font(.headline)
            if let s = s {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(s.mean)").font(.system(size: 36, weight: .bold)).foregroundColor(HealthUI.red)
                    Text("son 3 gün, her zamanki \(s.usual)").font(.subheadline).foregroundColor(.gray)
                }
                Text(s.high ? "Üç gündür her zamankinden yüksek. Yorgunluk, az uyku, kahve ya da hastalık yapabilir. Sürerse ya da kendini kötü hissedersen doktora danış." : "Her zamanki gibi.").font(.subheadline).foregroundColor(s.high ? .orange : .gray)
            } else {
                Text("Karşılaştırmak için en az \(RestHeart.need + 3) günlük nabız kaydı gerekiyor, şu an \(dots.count) gün var.").font(.subheadline).foregroundColor(.gray)
            }
            if dots.count > 1 {
                Chart {
                    ForEach(dots) { x in
                        LineMark(x: .value("Gün", x.id), y: .value("Nabız", x.v)).foregroundStyle(HealthUI.red)
                        PointMark(x: .value("Gün", x.id), y: .value("Nabız", x.v)).foregroundStyle(HealthUI.red).symbolSize(24)
                    }
                    if let u = s?.usual { RuleMark(y: .value("Her zamanki", u)).foregroundStyle(Color.gray.opacity(0.7)).lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 4])) }
                }
                .chartYScale(domain: lo...hi).frame(height: 170)
            }
            Toggle("Yükselince haber ver", isOn: $tells).tint(HealthUI.red)
            Text("Günün en düşük ölçümlerinden hesaplanır. Teşhis değildir, yalnız farkı gösterir.").font(.footnote).foregroundColor(.gray)
        }
    }
    private func bar(_ t: String, _ s: SleepDay.Side, _ top: Int, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(t).foregroundColor(.uiInk)
                Spacer(minLength: 8)
                Text("\(s.days) gün").font(.subheadline).foregroundColor(.gray)
            }
            GeometryReader { g in
                RoundedRectangle(cornerRadius: 6).fill(c).frame(width: max(8, g.size.width * CGFloat(s.steps) / CGFloat(max(1, top))))
            }.frame(height: 18)
            HStack(spacing: 16) {
                Text(HealthUI.fmt(s.steps) + " adım").font(.body.weight(.semibold)).foregroundColor(.uiInk)
                if s.bpm > 0 { Label("\(s.bpm)", systemImage: "heart.fill").font(.subheadline).foregroundColor(HealthUI.red) }
            }
        }
    }
    private var sleep: some View {
        let r = SleepDay.make(all)
        return box {
            Text("Uykun gününü nasıl etkiliyor").font(.headline)
            if let r = r {
                Text(SleepDay.text(r)).font(.subheadline).foregroundColor(.gray)
                let top = max(r.less.steps, r.more.steps)
                bar(hours(r.split) + " ve az uyuyunca", r.less, top, HealthUI.blue.opacity(0.55))
                bar("Daha çok uyuyunca", r.more, top, HealthUI.blue)
                Text("Sınır, kendi uyku ortalaman. Son 60 günün uyku, adım ve nabız kayıtlarından hesaplanır, bugün sayılmaz.").font(.footnote).foregroundColor(.gray)
            } else {
                Text("Karşılaştırmak için uykusu ve adımı kayıtlı en az 8 gün gerekiyor. Saati gece de takarsan dolar.").font(.subheadline).foregroundColor(.gray)
            }
        }
    }
    var body: some View {
        NavigationView {
            ScrollView { VStack(spacing: 14) { AnyView(heart); AnyView(sleep) }.padding(16) }
                .background(HealthUI.bgGray.ignoresSafeArea())
                .navigationTitle("Eğilimler").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }.navigationViewStyle(.stack)
        .onAppear { if !CommandLine.arguments.contains("-sayfa") { DayLog.refresh() }; all = DayLog.all }
    }
    /// Denetim: 28 gün, son üç günün nabzı yüksek, az uyunan günlerde az adım
    static func sample() {
        let t = Calendar.current.startOfDay(for: Date())
        DayLog.all = (1...28).reversed().map { i in
            let less = i % 3 == 0
            var r = DayRec(day: Calendar.current.date(byAdding: .day, value: -i, to: t)!)
            r.steps = less ? 5200 + i * 20 : 7600 + i * 15; r.sleep = less ? 330 : 455; r.bpm = less ? 78 : 74; r.rest = (i <= 3 ? 64 : 57) + i % 2
            return r
        }
    }
}
