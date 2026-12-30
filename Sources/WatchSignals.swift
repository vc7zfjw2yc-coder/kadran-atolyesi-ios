import SwiftUI
import UIKit

/// Saatten kendiliğinden gelen sinyalleri yazar: saatin kendi sayacı başlayınca ya da bitince telefona haber veriyor mu?
/// Yalnız dinler, saate bir şey göndermez. Yönetici: Ali Kıyak
final class WatchSignals: ObservableObject {
    static let shared = WatchSignals()
    struct Line: Identifiable { let id: Int; let at: Date; var text: String; var code = ""; var mark = false; var ours = false; var count = 1 }
    @Published private(set) var lines: [Line] = []
    @Published private(set) var on = false
    private var next = 0

    func start() {
        let m = Model.shared
        guard let id = m.deviceId else { return }
        lines = []; next = 0; on = true
        UIApplication.shared.isIdleTimerDisabled = true
        m.up.onRaw = { [weak self] ch, b, busy in DispatchQueue.main.async { self?.got(ch, b, busy) } }
        m.up.keep(id: id)
        mark("Dinleme başladı")
    }
    func stop() {
        guard on else { return }
        mark("Dinleme bitti")
        on = false
        UIApplication.shared.isIdleTimerDisabled = false
        Model.shared.up.onRaw = nil
    }
    func mark(_ t: String) { add(Line(id: next, at: Date(), text: t, mark: true)) }
    private func add(_ l: Line) { next += 1; lines.append(l); if lines.count > 600 { lines.removeFirst(100) } }

    func got(_ ch: String, _ b: [UInt8], _ busy: Bool) {
        guard on else { return }
        // 6f · komut · tür: aynı komut üst üste gelirse tek satırda sayılır
        let hex: [String] = b.prefix(40).map { (x: UInt8) -> String in String(format: "%02x", x) }
        let head: [String] = b.count > 2 && b[0] == 0x6f ? Array(hex[1...2]) : Array(hex.prefix(2))
        let code: String = ch + " " + head.joined(separator: " ")
        let text: String = hex.joined()
        if let l = lines.last, !l.mark, l.code == code, l.ours == busy { lines[lines.count - 1].count += 1; lines[lines.count - 1].text = text; return }
        add(Line(id: next, at: Date(), text: text, code: code, ours: busy))
    }

    static let marks = ["Saatte sayacı başlattım", "Saat çaldı", "Saatte Telefonu bul'a bastım", "Saatte egzersizi başlattım", "Saatte egzersizi bitirdim"]
    /// İşaretin 10 saniye çevresinde gelip başka zaman gelmeyen sinyaller
    var verdict: [String] {
        var out: [String] = []
        for n in WatchSignals.marks {
            let at = lines.filter { $0.mark && $0.text == n }.map { $0.at }
            guard !at.isEmpty else { continue }
            let sig = lines.filter { !$0.mark && !$0.ours }
            func near(_ l: Line) -> Bool { at.contains { abs($0.timeIntervalSince(l.at)) <= 10 } }
            var far = Set<String>(), new = Set<String>()
            for l in sig { if near(l) { new.insert(l.code) } else { far.insert(l.code) } }
            new.subtract(far)
            let found: String = new.sorted().joined(separator: ", ")
            out.append(new.isEmpty ? "\(n): yeni sinyal yok" : "\(n): sinyal var (\(found))")
        }
        return out
    }
    /// Denetim görüntüsü için örnek kayıt (saat yok)
    static func sample() {
        let s = shared
        s.on = true
        s.mark("Dinleme başladı")
        s.got("8002", [0x6f, 0xd0, 0x80, 1, 0, 72, 0x8f], false); s.got("8002", [0x6f, 0xd0, 0x80, 1, 0, 73, 0x8f], false)
        s.mark(marks[0]); s.got("8002", [0x6f, 0x08, 0x80, 1, 0, 82, 0x8f], true)
        s.mark(marks[2]); s.got("8002", [0x6f, 0xd8, 0x80, 1, 0, 1, 0x8f], false)
    }
    static func clock(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f.string(from: d) }
    static func row(_ l: Line) -> String {
        let t: String = clock(l.at)
        if l.mark { return "\(t) == \(l.text)" }
        let who: String = l.ours ? "(uygulama) " : ""
        let many: String = l.count > 1 ? " x\(l.count)" : ""
        return "\(t) \(who)\(l.code) | \(l.text)\(many)"
    }
    var report: String {
        let rows: [String] = lines.map { (l: Line) -> String in WatchSignals.row(l) }
        let all: [String] = verdict + [""] + rows
        return all.joined(separator: "\n")
    }
}

struct WatchSignalsPage: View {
    @ObservedObject private var s = WatchSignals.shared
    @State private var copied = false
    init() {}
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) { Text("\(n).").fontWeight(.semibold); Text(t) }.font(.system(size: 16)).fixedSize(horizontal: false, vertical: true)
    }
    private func lineView(_ l: WatchSignals.Line) -> some View {
        let design: Font.Design = l.mark ? .default : .monospaced
        let color: Color = l.mark ? Color.orange : l.ours ? Color.gray : Color.uiInk
        return Text(WatchSignals.row(l)).font(.system(size: 13, design: design)).foregroundColor(color)
            .lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
    }
    private var steps: some View {
        VStack(alignment: .leading, spacing: 8) {
            step(1, "Dinlemeyi başlat.")
            step(2, "Saatin kendi Sayaç uygulamasında 1 dakika kur, başlatınca alttaki ilk düğmeye bas.")
            step(3, "Saat çalınca \"Saat çaldı\"ya bas.")
            step(4, "Saatte Telefonu bul varsa ona da bas, sonra üçüncü düğmeye bas.")
            step(5, "Bir egzersiz başlat ve bitir, ikisinde de düğmesine bas.")
            step(6, "Durdur, sonucu kopyalayıp Claude'a gönder.")
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    @ViewBuilder private var buttons: some View {
        if s.on {
            ForEach(WatchSignals.marks, id: \.self) { n in Button(n) { s.mark(n) }.buttonStyle(Pill()) }
            Button("Durdur") { s.stop() }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
        } else {
            Button("Dinlemeyi başlat") { copied = false; s.start() }.buttonStyle(Pill(fill: ContentView.violet)).disabled(Model.shared.deviceId == nil)
            if Model.shared.deviceId == nil { Text("Önce Kadran sekmesinden saati seç.").font(.footnote).foregroundColor(.orange) }
            if !s.lines.isEmpty { Button(copied ? "Kopyalandı" : "Sonucu kopyala") { UIPasteboard.general.string = s.report; copied = true }.buttonStyle(Pill()) }
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                steps
                buttons
                ForEach(s.verdict, id: \.self) { Text($0).font(.system(size: 16, weight: .semibold)) }
                LazyVStack(alignment: .leading, spacing: 5) {
                    ForEach(s.lines.reversed()) { l in
                        lineView(l)
                    }
                }
            }
            .padding(18)
        }
        .background(Color.uiPage.ignoresSafeArea())
        .navigationTitle("Saatin kendi sayacı").navigationBarTitleDisplayMode(.inline)
        .onDisappear { s.stop() }
    }
}
