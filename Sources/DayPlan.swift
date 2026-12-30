import SwiftUI

/// Kadran takvimi: hafta içi, hafta sonu, fazla mesai ve vardiya günlerinde, seçilen saatler arasında o günün kadranı.
/// Aralık bitince önceki kadran döner. Aralığın içinde elle seçilen kadrana dokunmaz. Gece kadranı saatinde gece kadranı kalır. Yönetici: Ali Kıyak
enum DayPlan {
    private static var ud: UserDefaults { .standard }
    static let work = "is", rest = "son", over = "fm"
    static var on: Bool { ud.bool(forKey: "planOn") }
    /// Gün türü → kadran; yoksa o gün kadran değişmez
    static var faces: [String: Int] { get { ud.dictionary(forKey: "planFaces") as? [String: Int] ?? [:] } set { ud.set(newValue, forKey: "planFaces") } }
    /// Gün türü → [başlangıç, bitiş] dakikası
    static var hours: [String: [Int]] { get { ud.dictionary(forKey: "planHours") as? [String: [Int]] ?? [:] } set { ud.set(newValue, forKey: "planHours") } }
    static func range(_ k: String) -> (Int, Int) { let r = hours[k]; return r?.count == 2 ? (r![0], r![1]) : (8 * 60, 18 * 60) }
    static func name(_ k: String) -> String { k == work ? "Hafta içi" : k == rest ? "Hafta sonu" : k == over ? "Fazla mesai günü" : String(k.dropFirst(2)) }
    /// Ayarda görünen satırlar: vardiya geldiyse onun günleri de
    static var kinds: [String] { [work, rest] + (ShiftSync.overtime.isEmpty ? [] : [over]) + ShiftSync.names.map { "v:" + $0 } }
    /// Önce fazla mesai, sonra vardiya, sonra haftanın günü
    static func kind(_ f: [String: Int], shift: String?, overtime: Bool, weekend: Bool) -> String {
        if overtime, f[over] != nil { return over }
        if let s = shift, f["v:" + s] != nil { return "v:" + s }
        return weekend ? rest : work
    }
    static func pick(_ f: [String: Int], shift: String?, overtime: Bool, weekend: Bool) -> Int? { f[kind(f, shift: shift, overtime: overtime, weekend: weekend)] }
    /// Şu an takvimin istediği kadran; aralık dışındaysa nil. Gece yarısını geçen aralıkta gün, başladığı gündür
    static func active(_ now: Date = Date()) -> (key: String, face: Int)? {
        guard on else { return nil }
        let c = Calendar.current.dateComponents([.hour, .minute], from: now), m = (c.hour ?? 0) * 60 + (c.minute ?? 0), f = faces
        for back in [0, 1] {
            let d = now.addingTimeInterval(Double(-back) * 86400), day = ShiftSync.dayKey(d)
            let k = kind(f, shift: ShiftSync.days[day], overtime: ShiftSync.overtime.contains(day), weekend: Calendar.current.isDateInWeekend(d))
            let (from, to) = range(k), night = to <= from
            let inside = back == 0 ? m >= from && (night || m < to) : night && m < to
            if inside, let t = f[k], Gallery.name(t) != nil { return ("\(day)|\(k)|\(t)", t) }
        }
        return nil
    }
    /// Aralığın kadranı seçildi: bitince `back` dönsün
    static func adopt(_ a: (key: String, face: Int), back: Int) {
        if back != a.face, ud.object(forKey: "planBack") == nil { ud.set(back, forKey: "planBack") }
        ud.set(a.face, forKey: "planShown"); ud.set(a.key, forKey: "planState")
    }
    static func again() { ud.removeObject(forKey: "planState") }
    static func tick() {
        let now = active(), stored = ud.string(forKey: "planState")
        // hiç kullanılmadıysa dokunma
        guard now != nil || stored != nil || ud.object(forKey: "planBack") != nil else { return }
        let m = Model.shared, want = now?.key ?? ""
        guard stored != want, !(Smart.autoFaceOn && AutoFace.isNight), !m.busy, m.deviceId != nil, !FaceAlert.blocking else { return }
        let t: Int
        if let a = now {
            adopt(a, back: m.d.template); t = a.face
        } else {
            ud.set("", forKey: "planState")
            let back = ud.object(forKey: "planBack") as? Int, shown = ud.object(forKey: "planShown") as? Int
            ud.removeObject(forKey: "planBack")
            // aralıkta elle başka kadran seçildiyse o kalır
            guard let b = back, m.d.template == shown, Gallery.name(b) != nil else { return }
            t = b
        }
        if m.d.template != t { m.d.template = t }
        guard ud.object(forKey: "faceTpl") as? Int != t else { return }
        Model.keepLog((now == nil ? "Kadran takvimi bitti, dönülüyor: " : "Kadran takvimi: ") + (Gallery.name(t) ?? ""))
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
    @State private var faces = DayPlan.faces
    @State private var hours = DayPlan.hours
    init(acc: Color, row: @escaping (Int) -> AnyView, picker: @escaping (Binding<Int>) -> AnyView) { self.acc = acc; self.row = row; self.picker = picker }
    private func pick(_ k: String) -> Binding<Int> {
        Binding(get: { faces[k] ?? AutoFace.last }, set: { v in faces[k] = v == AutoFace.last ? nil : v; DayPlan.faces = faces; DayPlan.again() })
    }
    private func clock(_ k: String, _ i: Int) -> Binding<Date> {
        func pair() -> [Int] { if let r = hours[k], r.count == 2 { return r }; let d = DayPlan.range(k); return [d.0, d.1] }
        return Binding(get: { let v = pair()[i]; return Calendar.current.date(bySettingHour: v / 60, minute: v % 60, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            var r = pair(); r[i] = (c.hour ?? 0) * 60 + (c.minute ?? 0); hours[k] = r; DayPlan.hours = hours; DayPlan.again()
        })
    }
    var body: some View {
        Section {
            Toggle("Günlere göre kadran", isOn: $on).tint(acc).onChange(of: on) { _ in DayPlan.again() }
            if on {
                ForEach(DayPlan.kinds, id: \.self) { k in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(DayPlan.name(k)).font(.headline)
                        NavigationLink { picker(pick(k)) } label: { row(faces[k] ?? AutoFace.last) }
                        if faces[k] != nil {
                            DatePicker("Başlangıç", selection: clock(k, 0), displayedComponents: .hourAndMinute)
                            DatePicker("Bitiş", selection: clock(k, 1), displayedComponents: .hourAndMinute)
                        }
                    }.padding(.vertical, 2)
                }
            }
        } header: { Text("Kadran takvimi") } footer: {
            Text(on ? "Seçtiğin saatler arasında o günün kadranı yüklenir, bitince önceki kadranın döner. Saat uzaktaysa yaklaşınca yüklenir. \"En son kullandığım\" seçiliyse o gün kadran değişmez."
                 + (ShiftSync.days.isEmpty ? " Vardiya Takvimi'nden \"⌚ Saate\" gönderirsen vardiya günleri de burada çıkar." : "") : "Hafta içi, hafta sonu ve mesai günlerinde, seçtiğin saatler arasında başka kadran.")
        }
    }
}
