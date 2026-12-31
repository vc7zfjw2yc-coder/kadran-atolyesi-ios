import EventKit
import SwiftUI
import UIKit

/// İş programı: günün işleri saatiyle, sıradaki üç tanesi kadranda. Yönetici: Ali Kıyak
enum WorkPlan {
    /// days: 1 pazar … 7 cumartesi; boşsa yalnız `once` günü
    struct Job: Codable, Equatable, Identifiable { var id = String(UUID().uuidString.prefix(8)), name = "", minute = 9 * 60, days: [Int] = [], once = Date() }
    struct Item: Codable, Equatable, Identifiable { var id: String, name: String, at: Date, cal: Bool }
    static let most = 40, before = 10
    private static var ud: UserDefaults { .standard }
    private static let store = EKEventStore()
    static var list: [Job] {
        get { ud.data(forKey: "isProg").flatMap { try? JSONDecoder().decode([Job].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "isProg"); plan(); PackFace.changed(PackFace.jobs) }
    }
    static var calendar: Bool { get { ud.bool(forKey: "isProgTakvim") } set { ud.set(newValue, forKey: "isProgTakvim"); refresh() } }
    static var bell: Bool { get { ud.bool(forKey: "isProgZil") } set { ud.set(newValue, forKey: "isProgZil"); plan() } }
    static var events: [Item] {
        get { ud.data(forKey: "isProgOlay").flatMap { try? JSONDecoder().decode([Item].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "isProgOlay") }
    }
    /// Telefonun takvimi: bugün ve sonraki 6 gün. Yalnız okunur
    static func refresh() {
        ud.set(Date(), forKey: "isProgAt")
        let c = Calendar.current, from = c.startOfDay(for: Date()), was = events
        var a: [Item] = []
        if calendar, CalAlert.allowed, let to = c.date(byAdding: .day, value: 7, to: from) {
            a = store.events(matching: store.predicateForEvents(withStart: from, end: to, calendars: nil)).filter { !$0.isAllDay && $0.status != .canceled }
                .sorted { $0.startDate < $1.startDate }.prefix(60).map { Item(id: "t\(Int($0.startDate.timeIntervalSince1970))" + ($0.title ?? "").prefix(12), name: $0.title ?? "Randevu", at: $0.startDate, cal: true) }
        }
        guard a != was else { return }
        events = a; plan(); PackFace.changed(PackFace.jobs)
    }
    /// O günün işleri, saat sırasıyla
    static func day(_ d: Date) -> [Item] {
        let c = Calendar.current, w = c.component(.weekday, from: d)
        let mine = list.filter { $0.days.isEmpty ? c.isDate($0.once, inSameDayAs: d) : $0.days.contains(w) }
            .compactMap { j in c.date(bySettingHour: j.minute / 60, minute: j.minute % 60, second: 0, of: d).map { Item(id: j.id, name: j.name, at: $0, cal: false) } }
        return (mine + (calendar ? events.filter { c.isDate($0.at, inSameDayAs: d) } : [])).sorted { $0.at < $1.at }
    }
    /// Sıradaki işler: bugün kaldıysa bugünküler, yoksa işi olan ilk gün
    static func next(_ now: Date = Date()) -> (off: Int, items: [Item])? {
        for k in 0..<7 {
            guard let d = Calendar.current.date(byAdding: .day, value: k, to: now) else { continue }
            let a = day(d).filter { $0.at > now }
            if !a.isEmpty { return (k, a) }
        }
        return nil
    }
    static func title(_ off: Int, _ d: Date) -> String { off == 0 ? "Bugün" : off == 1 ? "Yarın" : DayBell.text(d, "EEEE") }
    static var key: String { next().map { n in "\(Prayer.dayKey(n.items[0].at))-\(n.off)-" + n.items.prefix(4).map { "\($0.id)\(Int($0.at.timeIntervalSince1970))\($0.name)" }.joined() } ?? "yok" + Prayer.dayKey(Date()) }
    static func tick() {
        let now = Date()
        if calendar, now.timeIntervalSince(ud.object(forKey: "isProgAt") as? Date ?? .distantPast) > 900 { refresh() }
        guard bell || !list.isEmpty, ud.string(forKey: "isProgGun") != Prayer.dayKey(now) else { return }
        ud.set(Prayer.dayKey(now), forKey: "isProgGun")
        // bir kerelik işler günü geçince silinir
        let c = Calendar.current, keep = list.filter { !$0.days.isEmpty || $0.once >= c.startOfDay(for: now) }
        if keep.count != list.count { list = keep } else { plan() }
    }
    static func plan() {
        guard bell else { DayBell.plan("isprog-", []); return }
        var o: [(id: String, at: Date, title: String, body: String)] = []
        for k in 0..<7 { if let d = Calendar.current.date(byAdding: .day, value: k, to: Date()) { for i in day(d) { o.append(("\(k)-" + i.id, i.at.addingTimeInterval(Double(-before) * 60), i.name, "\(before) dakika sonra, saat " + DayBell.text(i.at, "HH:mm"))) } } }
        DayBell.plan("isprog-", o)
    }
}

struct WorkPlanPage: View {
    @State private var list = WorkPlan.list
    @State private var cal = WorkPlan.calendar
    @State private var bell = WorkPlan.bell
    @State private var edit: WorkPlan.Job?
    @State private var denied = false
    private var violet: Color { ContentView.violet }
    init() {}
    private static let short = ["", "Paz", "Pzt", "Sal", "Çar", "Per", "Cum", "Cmt"]
    private func when(_ j: WorkPlan.Job) -> String { j.days.isEmpty ? DayBell.text(j.once, "d MMMM EEEE") : j.days.count == 7 ? "Her gün" : j.days.sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }.map { Self.short[$0] }.joined(separator: ", ") }
    var body: some View {
        let n = WorkPlan.next()
        Form {
            if let n = n {
                Section(WorkPlan.title(n.off, n.items[0].at)) { ForEach(n.items) { i in HStack(spacing: 12) { Text(DayBell.text(i.at, "HH:mm")).fontWeight(.semibold).foregroundColor(violet).monospacedDigit(); Text(i.name); Spacer(); if i.cal { Image(systemName: "calendar").foregroundColor(.gray) } } } }
            }
            Section {
                ForEach(list.sorted { $0.minute < $1.minute }) { j in
                    Button { edit = j } label: { HStack(spacing: 12) { Text(String(format: "%02d:%02d", j.minute / 60, j.minute % 60)).monospacedDigit().foregroundColor(.uiInk); VStack(alignment: .leading, spacing: 2) { Text(j.name).foregroundColor(.uiInk); Text(when(j)).font(.footnote).foregroundColor(.gray) } } }
                        .swipeActions { Button("Sil", role: .destructive) { list.removeAll { $0.id == j.id }; WorkPlan.list = list } }
                }
                Button { edit = WorkPlan.Job() } label: { Label("İş ekle", systemImage: "plus.circle.fill") }.tint(violet).disabled(list.count >= WorkPlan.most)
            } header: { Text("Senin işlerin") } footer: { Text(list.isEmpty ? "Bir kerelik ya da her hafta tekrarlayan iş yazabilirsin." : "Değiştirmek için dokun, silmek için sola kaydır.") }
            Section {
                Toggle("Telefonun takviminden de al", isOn: Binding(get: { cal }, set: { v in
                    denied = false
                    guard v else { cal = false; WorkPlan.calendar = false; return }
                    if CalAlert.allowed { cal = true; WorkPlan.calendar = true } else { CalAlert.ask { ok in cal = ok; WorkPlan.calendar = ok; denied = !ok } }
                })).tint(violet)
                if denied { Text("Takvim izni kapalı. iPhone Ayarları › Kadran Atölyesi › Takvimler'den aç.").font(.footnote).foregroundColor(.orange) }
                Toggle("10 dakika önce haber versin", isOn: Binding(get: { bell }, set: { bell = $0; WorkPlan.bell = $0 })).tint(violet)
            } footer: { Text("Kadranda sıradaki üç iş yazar. Bir işin saati geçince kadran bir kez yenilenir.") }
        }
        .sheet(item: $edit) { j in WorkJobEdit(j: j, weekly: !j.days.isEmpty) { x in if let i = list.firstIndex(where: { $0.id == x.id }) { list[i] = x } else { list.append(x) }; WorkPlan.list = list } }
    }
}
private struct WorkJobEdit: View {
    @State var j: WorkPlan.Job
    @State var weekly: Bool
    let done: (WorkPlan.Job) -> Void
    @Environment(\.dismiss) private var dismiss
    private let week = [(2, "Pazartesi"), (3, "Salı"), (4, "Çarşamba"), (5, "Perşembe"), (6, "Cuma"), (7, "Cumartesi"), (1, "Pazar")]
    private var time: Binding<Date> { Binding(get: { Calendar.current.date(bySettingHour: j.minute / 60, minute: j.minute % 60, second: 0, of: Date()) ?? Date() }, set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); j.minute = (c.hour ?? 0) * 60 + (c.minute ?? 0) }) }
    var body: some View {
        NavigationView {
            Form {
                TextField("Örneğin Toplantı", text: Binding(get: { j.name }, set: { j.name = String($0.prefix(40)) }))
                DatePicker("Saat", selection: time, displayedComponents: .hourAndMinute)
                Picker("Tekrar", selection: $weekly) { Text("Bir kez").tag(false); Text("Her hafta").tag(true) }.pickerStyle(.segmented)
                if weekly { Section("Günler") { ForEach(week, id: \.0) { d in Button { if let i = j.days.firstIndex(of: d.0) { j.days.remove(at: i) } else { j.days.append(d.0) } } label: { HStack { Text(d.1).foregroundColor(.uiInk); Spacer(); if j.days.contains(d.0) { Image(systemName: "checkmark").foregroundColor(ContentView.violet) } } } } } }
                else { DatePicker("Gün", selection: $j.once, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date).environment(\.locale, Locale(identifier: "tr_TR")) }
            }
            .navigationTitle("İş").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Kaydet") { j.name = j.name.trimmingCharacters(in: .whitespaces); if !weekly { j.days = [] }; done(j); dismiss() }.disabled(j.name.trimmingCharacters(in: .whitespaces).isEmpty || (weekly && j.days.isEmpty)) }
            }
        }.navigationViewStyle(.stack)
    }
}
