import SwiftUI

/// Saatin kendi alarmları. KIE OS kaydından (27.12.2026 23:22): 9c 70 [0] sayı, [3] liste, [4] boş numara; 9c 71 yaz (0 ekle, 1 değiştir).
/// Silme komutu kayıtta yok: alarm kapatılır, yeri sonra yeniden kullanılır. Yönetici: Ali Kıyak
struct WatchAlarm: Identifiable, Equatable {
    var number = 0, kind: UInt8 = 4
    var name = "Alarm", hour = 7, minute = 0, on = true
    /// Bilmediğimiz alanlar geldiği gibi geri yazılır
    var days: UInt8 = 0x7f, f5: [UInt8] = [0, 0], f7: UInt8 = 7, f8: UInt8 = 2
    var id: Int { number }

    /// [işlem][numara 2][1][tür] ve alanlar: 1 ad, 2 günler, 4 saat dakika, 5 ?, 6 açık, 7 ?, 8 ?
    func packet(new: Bool) -> [UInt8] {
        var o: [UInt8] = [new ? 0 : 1, UInt8(number & 0xff), UInt8(number >> 8), 1, kind]
        if kind == 4 {
            var n: [UInt8] = []
            for c in name { let u = [UInt8](String(c).utf8); if n.count + u.count > 24 { break }; n += u }
            o += [1, UInt8(n.count)]; o += n
        }
        o += [2, 1, days, 4, 2, UInt8(hour), UInt8(minute), 5, UInt8(f5.count)]
        o += f5
        o += [6, 1, on ? 1 : 0, 7, 1, f7, 8, 1, f8]
        return o
    }
    init() {}
    init?(_ p: [UInt8]) {
        guard p.count > 6 else { return nil }
        number = Int(p[1]) | Int(p[2]) << 8; kind = p[4]
        if kind != 4 { name = "Hatırlatma" }
        var i = 5, ok = false
        while i + 1 < p.count {
            let t = p[i], n = Int(p[i + 1])
            guard i + 2 + n <= p.count else { break }
            let v = Array(p[(i + 2)..<(i + 2 + n)])
            switch t {
            case 1: name = String(bytes: v, encoding: .utf8) ?? "Alarm"
            case 2: if let x = v.first { days = x }
            case 4: if v.count >= 2 { hour = Int(v[0]); minute = Int(v[1]); ok = true }
            case 5: f5 = v
            case 6: on = v.first == 1
            case 7: if let x = v.first { f7 = x }
            case 8: if let x = v.first { f8 = x }
            default: break
            }
            i += 2 + n
        }
        if !ok { return nil }
    }
}

enum WatchAlarms {
    typealias Talk = Uploader.Talk
    /// Saatteki bütün alarmlar; okunamazsa nil
    static func list(_ t: Talk) -> [WatchAlarm]? {
        guard let c = t.ask(0x9c, 0x70, [0]), c.count >= 2 else { return nil }
        let n = Int(c[1])
        guard n > 0 else { return [] }
        guard let first = t.ask(0x9c, 0x70, [3]) else { return nil }
        var out: [WatchAlarm] = []
        if let a = WatchAlarm(first) { out.append(a) }
        for _ in 1..<max(1, n) { if let r = t.next(0x9c), let a = WatchAlarm(r) { out.append(a) } }
        return out
    }
    static func write(_ t: Talk, _ a: WatchAlarm) -> Bool { t.ask(0x9c, 0x71, a.packet(new: false)) != nil }
    /// Yeni alarm; saatin verdiği numarayla döner
    static func add(_ t: Talk, _ a: WatchAlarm) -> WatchAlarm? {
        guard let f = t.ask(0x9c, 0x70, [4]), let n = f.first, n > 0 else { return nil }
        var b = a; b.number = Int(n)
        return t.ask(0x9c, 0x71, b.packet(new: true)) != nil ? b : nil
    }
    /// Saatle konuşma; meşgulse sırasını bekler
    static func talk(left: Int = 10, _ work: @escaping (Talk) -> Void, _ done: @escaping (Bool, String) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId else { done(false, "Önce saati seç."); return }
        guard !m.busy, !m.up.busy else {
            if left > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { talk(left: left - 1, work, done) } } else { done(false, "Saat meşgul, biraz sonra yeniden dene.") }
            return
        }
        m.busy = true; m.up.script = work
        m.up.upload(id: id, file: nil, faceId: 0) { ok, t in m.up.script = nil; m.busy = false; done(ok, t) }
    }
}

/// Sayaç başlayınca saate alarm da kurulur: telefon uzakta ya da uygulama kapalıyken saat kendisi çalar.
/// Telefon yakındaysa sayaç bitince alarm çalmadan kapatılır.
enum TimerAlarm {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.bool(forKey: "timAlarm") }
    /// Saatte bizim kullandığımız alarm yerleri
    private static var slots: [Int] { get { ud.array(forKey: "timSlots") as? [Int] ?? [] } set { ud.set(newValue, forKey: "timSlots") } }
    private static var sent: String { get { ud.string(forKey: "timAlarmKey") ?? "" } set { ud.set(newValue, forKey: "timAlarmKey") } }
    private static var working = false, fails = 0

    /// Alarm yalnız dakikayla kurulur: bitişten sonraki dakika (son 15 saniyedeyse bir sonraki)
    static func time(_ end: Date) -> (h: Int, m: Int) {
        let up = Date(timeIntervalSinceReferenceDate: ceil((end.timeIntervalSinceReferenceDate + 15) / 60) * 60)
        let c = Calendar.current.dateComponents([.hour, .minute], from: up)
        return (c.hour ?? 0, c.minute ?? 0)
    }
    static func key(_ r: [MyTimer]) -> String { r.map { t in let x = time(t.end!); return "\(t.name) \(x.h):\(x.m)" }.joined(separator: "|") }

    static func apply() {
        let r = on ? Timers.running : [], k = key(r)
        guard !working, k != sent else { return }
        guard Model.shared.deviceId != nil else { return }
        working = true
        let have = slots
        var used: [Int] = [], good = true
        WatchAlarms.talk({ t in
            guard let now = WatchAlarms.list(t) else { good = false; return }
            for (i, x) in r.enumerated() {
                let at = time(x.end!)
                var a = WatchAlarm()
                a.name = x.name; a.hour = at.h; a.minute = at.m; a.on = true
                if i < have.count, let old = now.first(where: { $0.number == have[i] }) {
                    a.number = old.number
                    if WatchAlarms.write(t, a) { used.append(a.number) } else { good = false }
                } else if let b = WatchAlarms.add(t, a) { used.append(b.number) } else { good = false }
            }
            for n in have.dropFirst(r.count) {
                guard var old = now.first(where: { $0.number == n }) else { continue }
                used.append(n)
                if old.on { old.on = false; if !WatchAlarms.write(t, old) { good = false } }
            }
        }) { ok, why in
            working = false
            if !used.isEmpty || ok && good { slots = used }
            if ok, good {
                sent = k; fails = 0
                Model.keepLog(r.isEmpty ? "Sayaç alarmı saatte kapatıldı" : "Sayaç alarmı saate kuruldu: " + k)
                if key(on ? Timers.running : []) != k { apply() }   // bu sırada değişti
            } else {
                fails += 1
                if fails == 1 { Model.keepLog("Sayaç alarmı saate yazılamadı: " + (ok ? "yanıt gelmedi" : why)) }
                if fails < 40 { DispatchQueue.main.asyncAfter(deadline: .now() + (fails < 4 ? 3 : 30)) { apply() } }
            }
        }
    }
    static func resume() { fails = 0; if on || !sent.isEmpty { apply() } }
}

struct WatchAlarmPage: View {
    let acc: Color
    @State private var list: [WatchAlarm] = []
    @State private var known = false
    @State private var note = ""
    @State private var edit: WatchAlarm?
    @ObservedObject private var m = Model.shared
    init(acc: Color) { self.acc = acc }

    private func read() {
        var got: [WatchAlarm]?
        note = "Saatten okunuyor…"
        WatchAlarms.talk({ got = WatchAlarms.list($0) }) { ok, t in
            if ok, let all = got { let g = all.filter { $0.number != LeftAlarm.slot }; GoodNight.note(g); list = g.sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }; known = true; note = "" }
            else { note = ok ? "Saat alarm listesini göndermedi, yeniden dene." : t }
        }
    }
    private func save(_ a: WatchAlarm) {
        var good = false
        note = "Saate gönderiliyor…"
        WatchAlarms.talk({ t in good = a.number == 0 ? WatchAlarms.add(t, a) != nil : WatchAlarms.write(t, a) }) { ok, t in
            if ok, good { read() } else { note = ok ? "Saat alarmı almadı, yeniden dene." : t }
        }
    }
    private var wait: Bool { note.hasSuffix("…") }
    private func row(_ a: WatchAlarm) -> some View {
        HStack {
            Button { edit = a } label: {
                VStack(alignment: .leading, spacing: 1) {
                    Text(String(format: "%02d:%02d", a.hour, a.minute)).font(.system(size: 26, weight: .medium)).monospacedDigit().foregroundColor(a.on ? .uiInk : .gray)
                    Text(a.name + (a.days == 0x7f ? ", her gün" : ", seçili günler")).font(.footnote).foregroundColor(.gray)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            Toggle("", isOn: Binding(get: { a.on }, set: { v in var b = a; b.on = v; save(b) })).labelsHidden().tint(acc)
        }
    }
    var body: some View {
        Form {
            if known {
                Section {
                    if list.isEmpty { Text("Saatte alarm yok").foregroundColor(.gray) }
                    ForEach(list) { row($0) }
                    Button("Alarm ekle") { edit = WatchAlarm() }
                } footer: { Text("Alarm saatin içinde durur, telefon uzaktayken de çalar. Buradan silinemiyor: kapat ya da saatini değiştir, silmek için saatin Alarm uygulamasını kullan.") }
                .disabled(wait)
            }
            PhoneAlarmRows(acc: acc)
            Section { Button("Saatten yeniden oku") { read() }.disabled(wait) } footer: { if !note.isEmpty { Text(note).foregroundColor(.orange) } }
        }
        .sheet(item: $edit) { a in AlarmEdit(a: a) { save($0) } }
        .onAppear {
            if CommandLine.arguments.contains("-sayfa") { var x = WatchAlarm(); x.number = 1; x.minute = 10; var y = WatchAlarm(); y.number = 2; y.hour = 8; y.minute = 25; y.on = false; y.name = "İlaç"; list = [x, y]; known = true }
            else if !known { read() }
        }
    }
}

private struct AlarmEdit: View {
    @State var a: WatchAlarm
    let done: (WatchAlarm) -> Void
    @Environment(\.dismiss) private var dismiss
    init(a: WatchAlarm, done: @escaping (WatchAlarm) -> Void) { _a = State(initialValue: a); self.done = done }
    private var time: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: a.hour, minute: a.minute, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            a.hour = c.hour ?? 0; a.minute = c.minute ?? 0
        })
    }
    var body: some View {
        NavigationView {
            Form {
                DatePicker("Saat", selection: time, displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden()
                if a.kind == 4 { TextField("Adı", text: Binding(get: { a.name }, set: { a.name = String($0.prefix(16)) })) }
            }
            .navigationTitle(a.number == 0 ? "Alarm ekle" : "Alarmı değiştir").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Kaydet") { var b = a; b.on = true; if b.name.isEmpty { b.name = "Alarm" }; done(b); dismiss() } }
            }
        }
    }
}

extension FaceCheck {
    static func alarms(_ lines: inout [String], _ bytes: (String) -> [UInt8]) {
        // KIE OS'un gönderdiği ve saatin döndürdüğü baytlar
        var a = WatchAlarm(); a.number = 1; a.hour = 23; a.minute = 23
        lines.append("EGZ|alarm ekle=\(a.packet(new: true) == bytes("00010001040105416c61726d02017f04021717050200000601010701070801 02".replacingOccurrences(of: " ", with: "")))")
        a.on = false
        lines.append("EGZ|alarm kapat=\(a.packet(new: false) == bytes("01010001040105416c61726d02017f0402171705020000060100070107080102"))")
        let r = WatchAlarm(bytes("03030001040105416c61726d02017f0402081905020000060101070107080102"))
        lines.append("EGZ|alarm oku|\(r.map { "\($0.number) \($0.hour):\($0.minute) \($0.on) \($0.name)" } ?? "YOK")")
        let q = "00040001 0102016f0402171b05020000060101070102080100".replacingOccurrences(of: " ", with: "")
        lines.append("EGZ|öbür tür geri yazma=\(WatchAlarm(bytes(q))?.packet(new: true) == bytes(q))")
        let c = Calendar.current, d = c.date(bySettingHour: 23, minute: 59, second: 50, of: Date())!, e = c.date(bySettingHour: 10, minute: 5, second: 20, of: Date())!
        lines.append("EGZ|dakika|\(TimerAlarm.time(d))|\(TimerAlarm.time(e))")
    }
}
