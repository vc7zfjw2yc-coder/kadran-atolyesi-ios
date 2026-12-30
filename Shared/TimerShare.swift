import ActivityKit
import AppIntents
import Foundation
import SwiftUI

@_silgen_name("notify_register_check") private func kRegister(_ name: UnsafePointer<CChar>, _ token: UnsafeMutablePointer<Int32>) -> UInt32
@_silgen_name("notify_set_state") private func kSet(_ token: Int32, _ state: UInt64) -> UInt32
@_silgen_name("notify_get_state") private func kGet(_ token: Int32, _ state: UnsafeMutablePointer<UInt64>) -> UInt32

/// Uygulamadan widget'a kısa yazı geçirir. Ücretsiz imzada ortak klasör (App Group) güvenilir olmadığı için iOS'un bildirim
/// sayılarına 8'er bayt yazılır; uygulama açık kaldıkça durur, widget okuyunca kendi yanında saklar. Yönetici: Ali Kıyak
struct TimerLink {
    static let food = TimerLink("sayac"), way = TimerLink("yon"), degree = TimerLink("derece")
    /// Sayaç listesi: ilk dört yer Sayaçlarım widget'ında görünür, hepsi Tek sayaç'ta seçilebilir. step alanında sayacın kısa kimliği durur
    static let slots = (0..<8).map { TimerLink("liste\($0)") }
    private let count = 15
    private let tokens: [Int32]
    init(_ n: String) { tokens = (0...15).map { i in var t: Int32 = -1; return kRegister("com.alikiyak.\(n).\(i)", &t) == 0 ? t : -1 } }
    private func sum(_ b: [UInt8]) -> UInt64 { b.reduce(UInt64(5381)) { ($0 &* 33 &+ UInt64($1)) & 0xffffffff } }
    func write(_ s: String) {
        let b = Array(s.utf8)
        guard b.count <= count * 8, !tokens.contains(-1) else { return }
        _ = kSet(tokens[0], 0)
        for i in 0..<count {
            var v: UInt64 = 0
            for k in 0..<8 where i * 8 + k < b.count { v |= UInt64(b[i * 8 + k]) << UInt64(8 * k) }
            _ = kSet(tokens[i + 1], v)
        }
        _ = kSet(tokens[0], 77 << 48 | UInt64(b.count) << 32 | sum(b))
    }
    func read() -> String? {
        var h: UInt64 = 0
        guard !tokens.contains(-1), kGet(tokens[0], &h) == 0, h >> 48 == 77 else { return nil }
        let n = Int(h >> 32 & 0xffff)
        guard n <= count * 8 else { return nil }
        var b: [UInt8] = []
        for i in 0..<count { var v: UInt64 = 0; _ = kGet(tokens[i + 1], &v); for k in 0..<8 { b.append(UInt8(v >> UInt64(8 * k) & 0xff)) } }
        b = Array(b.prefix(n))
        return sum(b) == h & 0xffffffff ? String(bytes: b, encoding: .utf8) : nil
    }
}

/// Telefonda görünen sayaç
struct TimerCardState: Codable, Hashable {
    var name = "Yemek sayacı", step = ""      // step: "3/9" ya da boş
    var start: Date?, end: Date?
    var minutes = 10, more = 0
    var packed: String {
        func t(_ d: Date?) -> String { d.map { String(Int($0.timeIntervalSince1970.rounded())) } ?? "" }
        return [name.replacingOccurrences(of: "|", with: " "), step, t(start), t(end), String(minutes), String(more)].joined(separator: "|")
    }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count == 6 else { return nil }
        func t(_ x: String) -> Date? { Double(x).map { Date(timeIntervalSince1970: $0) } }
        name = p[0]; step = p[1]; start = t(p[2]); end = t(p[3]); minutes = Int(p[4]) ?? 10; more = Int(p[5]) ?? 0
    }
}

struct TimerCardAttributes: ActivityAttributes {
    typealias ContentState = TimerCardState
    var kind = 0
}

/// Karttaki ve widget'taki düğmeler. Bu tür düğmeleri iOS uygulamanın içinde çalıştırır; işi uygulama açılışta buraya bağlar
enum TimerHook {
    static var go: ((_ start: Bool, _ paired: Bool) -> Void)?
    static var pick: ((_ key: String, _ start: Bool) -> Void)?
}

@available(iOS 17.0, *)
struct TimerStartIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Sayacı başlat"
    static var isDiscoverable: Bool = false
    init() {}
    @MainActor func perform() async throws -> some IntentResult { TimerHook.go?(true, true); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}
@available(iOS 17.0, *)
struct TimerStopIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Sayacı durdur"
    static var isDiscoverable: Bool = false
    /// true: widget'a bağlı sayaç, false: karttaki
    @Parameter(title: "Bağlı sayaç") var paired: Bool
    init() { paired = false }
    init(paired: Bool) { self.paired = paired }
    @MainActor func perform() async throws -> some IntentResult { TimerHook.go?(false, paired); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}

/// Sayaçlarım widget'ında tek sayacın düğmesi
@available(iOS 17.0, *)
struct TimerPickIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Sayacı başlat ya da durdur"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Sayaç") var key: String
    @Parameter(title: "Başlat") var start: Bool
    init() { key = ""; start = true }
    init(key: String, start: Bool) { self.key = key; self.start = start }
    @MainActor func perform() async throws -> some IntentResult { TimerHook.pick?(key, start); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}

enum TimerLook {
    static let track = Color(red: 27 / 255, green: 27 / 255, blue: 54 / 255), gray = Color(white: 0.6)
    static let violet = Color(red: 164 / 255, green: 20 / 255, blue: 238 / 255), blue = Color(red: 36 / 255, green: 86 / 255, blue: 230 / 255)
    static func hm(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"; return f.string(from: d) }
}

/// Mor-mavi halka; part: kalan oran
struct TimerRing: View {
    var part: CGFloat, width: CGFloat
    var body: some View {
        ZStack {
            Circle().stroke(TimerLook.track, lineWidth: width)
            Circle().trim(from: 0, to: max(0, min(1, part)))
                .stroke(AngularGradient(colors: [TimerLook.violet, TimerLook.blue], center: .center), style: StrokeStyle(lineWidth: width, lineCap: .butt)).rotationEffect(.degrees(-90))
        }.padding(width / 2)
    }
}

/// Ana ekran widget'ı
@available(iOS 17.0, *)
struct TimerHomeView: View {
    var s: TimerCardState, now: Date
    /// Doluysa düğmeler Yemek yerine bu sayacı başlatır
    var key: String? = nil
    var body: some View {
        let on = s.end.map { $0 > now } ?? false, done = !on && (s.end.map { $0.addingTimeInterval(60) > now } ?? false)
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if let i = s.step.firstIndex(of: "/") {
                    (Text(s.step[..<i]).font(.system(size: 19, weight: .bold)).foregroundColor(.white) + Text(s.step[i...]).font(.system(size: 12)).foregroundColor(TimerLook.gray))
                }
                Text(s.name).font(.system(size: 13, weight: .medium)).foregroundColor(TimerLook.gray).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            ZStack {
                let total = max(1, (s.end ?? now).timeIntervalSince(s.start ?? now))
                TimerRing(part: on ? CGFloat(s.end!.timeIntervalSince(now) / total) : done ? 1 : 0, width: 10)
                if on, let e = s.end {
                    Text(timerInterval: now...e, countsDown: true).font(.system(size: 21)).monospacedDigit().multilineTextAlignment(.center).foregroundColor(.white).minimumScaleFactor(0.6).lineLimit(1).frame(width: 68)
                } else { Text(done ? "Bitti" : "\(s.minutes) dk").font(.system(size: 20, weight: done ? .semibold : .regular)).foregroundColor(.white) }
            }
            if let k = key { Button(intent: TimerPickIntent(key: k, start: !on)) { label(on ? "Durdur" : "Başlat") }.buttonStyle(.plain) }
            else if on { Button(intent: TimerStopIntent(paired: true)) { label("Durdur") }.buttonStyle(.plain) } else { Button(intent: TimerStartIntent()) { label("Başlat") }.buttonStyle(.plain) }
        }
    }
    private func label(_ t: String) -> some View {
        Text(t).font(.system(size: 12, weight: .semibold)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 24).background(Capsule().fill(Color.white.opacity(0.17)))
    }
}

/// Sayaçlarım: dört sayaç yan yana, her biri kendi düğmesiyle
@available(iOS 17.0, *)
struct TimerListView: View {
    var list: [TimerCardState], now: Date
    var body: some View {
        if list.isEmpty { Text("Uygulamayı bir kez aç, sayaçların buraya gelir.").font(.system(size: 14)).foregroundColor(TimerLook.gray).multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity) }
        else { HStack(spacing: 8) { ForEach(list, id: \.step) { cell($0).frame(maxWidth: 110) } }.frame(maxWidth: .infinity, maxHeight: .infinity) }
    }
    private func cell(_ s: TimerCardState) -> some View {
        let on = s.end.map { $0 > now } ?? false, done = !on && (s.end.map { $0.addingTimeInterval(60) > now } ?? false)
        let total = max(1, (s.end ?? now).timeIntervalSince(s.start ?? now))
        let part: CGFloat = on ? CGFloat(s.end!.timeIntervalSince(now) / total) : done ? 1 : 0
        return VStack(spacing: 6) {
            Text(s.name).font(.system(size: 13, weight: .medium)).foregroundColor(TimerLook.gray).lineLimit(1).minimumScaleFactor(0.6)
            ZStack {
                TimerRing(part: part, width: 8)
                if on, let e = s.end {
                    Text(timerInterval: now...e, countsDown: true).font(.system(size: 16)).monospacedDigit().multilineTextAlignment(.center).foregroundColor(.white).minimumScaleFactor(0.6).lineLimit(1).frame(width: 48)
                } else { Text(done ? "Bitti" : "\(s.minutes) dk").font(.system(size: 15, weight: done ? .semibold : .regular)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6).frame(width: 50) }
            }.aspectRatio(1, contentMode: .fit)
            Button(intent: TimerPickIntent(key: s.step, start: !on)) {
                Text(on ? "Durdur" : "Başlat").font(.system(size: 12, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity).frame(height: 26).background(Capsule().fill(Color.white.opacity(0.17)))
            }.buttonStyle(.plain)
        }
    }
}

/// Kilit ekranındaki kart
struct TimerLockView: View {
    var s: TimerCardState, over: Bool
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                if !over, let a = s.start, let e = s.end, e > a {
                    ProgressView(timerInterval: a...e, countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() }).progressViewStyle(.circular).tint(TimerLook.violet)
                    Text(timerInterval: a...e, countsDown: true).font(.system(size: 17, weight: .medium)).monospacedDigit().multilineTextAlignment(.center).foregroundColor(.white).minimumScaleFactor(0.6).lineLimit(1).frame(width: 56)
                } else { TimerRing(part: 1, width: 7); Text("Bitti").font(.system(size: 16, weight: .semibold)).foregroundColor(.white) }
            }.frame(width: 76, height: 76)
            VStack(alignment: .leading, spacing: 3) {
                if let i = s.step.firstIndex(of: "/") {
                    (Text(s.step[..<i]).font(.system(size: 22, weight: .bold)).foregroundColor(.white) + Text(s.step[i...]).font(.system(size: 14)).foregroundColor(TimerLook.gray))
                }
                Text(s.name).font(.system(size: 17, weight: .medium)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
                Text(s.more > 0 ? (s.end.map { TimerLook.hm($0) + " · " } ?? "") + "+\(s.more) sayaç" : s.end.map { "Bitiş " + TimerLook.hm($0) } ?? "").font(.system(size: 13)).foregroundColor(TimerLook.gray).lineLimit(1)
            }
            Spacer(minLength: 0)
            if #available(iOS 17.0, *), !over {
                Button(intent: TimerStopIntent(paired: false)) { Text("Durdur").font(.system(size: 14, weight: .semibold)).foregroundColor(.white).padding(.horizontal, 14).frame(height: 36).background(Capsule().fill(Color.white.opacity(0.17))) }.buttonStyle(.plain)
            }
        }.padding(14)
    }
}
