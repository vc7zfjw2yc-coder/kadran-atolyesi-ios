import SwiftUI

/// Kadran takvimi: hafta içi, hafta sonu, fazla mesai ve vardiya günlerinin kadranı. Günde bir kez, seçilen saatte değişir;
/// arada elle seçilen kadrana dokunmaz. Gece kadranı açıksa o biter bitmez günün kadranı gelir. Design: Ali Kıyak
enum DayPlan {
    private static var ud: UserDefaults { .standard }
    static let work = "is", rest = "son", over = "fm"
    static var on: Bool { ud.bool(forKey: "planOn") }
    static var at: Int { ud.object(forKey: "planMin") as? Int ?? 6 * 60 }
    /// Gün türü → kadran; yoksa o gün kadran değişmez
    static var faces: [String: Int] { get { ud.dictionary(forKey: "planFaces") as? [String: Int] ?? [:] } set { ud.set(newValue, forKey: "planFaces") } }
    static func name(_ k: String) -> String { k == work ? "Hafta içi" : k == rest ? "Hafta sonu" : k == over ? "Fazla mesai günü" : String(k.dropFirst(2)) }
    /// Ayarda görünen satırlar: vardiya geldiyse onun günleri de
    static var kinds: [String] { [work, rest] + (ShiftSync.overtime.isEmpty ? [] : [over]) + ShiftSync.names.map { "v:" + $0 } }
    /// Önce fazla mesai, sonra vardiya, sonra haftanın günü
    static func pick(_ f: [String: Int], shift: String?, overtime: Bool, weekend: Bool) -> Int? {
        if overtime, let t = f[over] { return t }
        if let s = shift, let t = f["v:" + s] { return t }
        return f[weekend ? rest : work]
    }
    static func face(_ d: Date) -> Int? {
        let k = ShiftSync.dayKey(d)
        return pick(faces, shift: ShiftSync.days[k], overtime: ShiftSync.overtime.contains(k), weekend: Calendar.current.isDateInWeekend(d)).flatMap { Gallery.name($0) == nil ? nil : $0 }
    }
    /// Gün, seçilen saatte başlar
    static func day(_ now: Date = Date()) -> Date { now.addingTimeInterval(-Double(at) * 60) }
    static func done(_ now: Date = Date()) { ud.set(ShiftSync.dayKey(day(now)), forKey: "planDone") }
    static func again() { ud.removeObject(forKey: "planDone") }
    static func tick() {
        guard on else { return }
        let m = Model.shared, d = day()
        guard ud.string(forKey: "planDone") != ShiftSync.dayKey(d), !(Smart.autoFaceOn && AutoFace.isNight), !m.busy, m.deviceId != nil, !FaceAlert.blocking else { return }
        done()
        guard let t = face(d) else { return }
        if m.d.template != t { m.d.template = t }
        guard ud.object(forKey: "faceTpl") as? Int != t else { return }
        Model.keepLog("Günün kadranına geçiliyor: " + (Gallery.name(t) ?? ""))
        ud.set(true, forKey: "facePending")
    }
}

extension ShiftSync {
    private static var object: [String: Any]? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
    static var days: [String: String] { object?["g"] as? [String: String] ?? [:] }
    static var overtime: Set<String> { Set(object?["fm"] as? [String] ?? []) }
    /// Bugünden sonraki vardiya adları
    static var names: [String] { let t = dayKey(Date()); return Set(days.filter { $0.key >= t && !$0.value.isEmpty }.values).sorted() }
}

struct DayPlanRows: View {
    let acc: Color
    let row: (Int) -> AnyView
    let picker: (Binding<Int>) -> AnyView
    @AppStorage("planOn") private var on = false
    @AppStorage("planMin") private var at = 6 * 60
    @State private var faces = DayPlan.faces
    init(acc: Color, row: @escaping (Int) -> AnyView, picker: @escaping (Binding<Int>) -> AnyView) { self.acc = acc; self.row = row; self.picker = picker }
    private func pick(_ k: String) -> Binding<Int> {
        Binding(get: { faces[k] ?? AutoFace.last }, set: { v in faces[k] = v == AutoFace.last ? nil : v; DayPlan.faces = faces; DayPlan.again() })
    }
    private var clock: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: at / 60, minute: at % 60, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d); at = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        })
    }
    var body: some View {
        Section {
            Toggle("Günlere göre kadran", isOn: $on).tint(acc)
            if on {
                DatePicker("Değişme saati", selection: clock, displayedComponents: .hourAndMinute)
                ForEach(DayPlan.kinds, id: \.self) { k in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(DayPlan.name(k)).font(.headline)
                        NavigationLink { picker(pick(k)) } label: { row(faces[k] ?? AutoFace.last) }
                    }.padding(.vertical, 2)
                }
            }
        } header: { Text("Kadran takvimi") } footer: {
            Text(on ? "Günde bir kez, bu saatte kadran yüklenir. Gün içinde elle değiştirdiğin kadran ertesi güne kadar kalır. \"En son kullandığım\" seçiliyse o gün kadran değişmez."
                 + (ShiftSync.days.isEmpty ? " Vardiya Takvimi'nden \"⌚ Saate\" gönderirsen vardiya günleri de burada çıkar." : "") : "Hafta içi, hafta sonu ve mesai günlerinde başka kadran.")
        }
    }
}
