import SwiftUI
import MapKit

/// Konum geçmişi: harita/semt takibi açıkken gidilen yerler uygulamada kaydedilir (30 gün). Yönetici: Ali Kıyak
struct RoutePoint: Codable { var t: Date; var lat: Double; var lon: Double }

enum RouteLog {
    static var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("konum-gecmisi.json") }
    static var on: Bool {
        get { UserDefaults.standard.object(forKey: "routeOn") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "routeOn") }
    }
    static func all() -> [RoutePoint] {
        guard let d = try? Data(contentsOf: url), let a = try? JSONDecoder().decode([RoutePoint].self, from: d) else { return [] }
        return a
    }
    /// 50 m'den az kıpırdamayı ve kötü konumu kaydetme
    static func add(_ l: CLLocation) {
        guard on, l.horizontalAccuracy >= 0, l.horizontalAccuracy < 100 else { return }
        var a = all()
        if let last = a.last, CLLocation(latitude: last.lat, longitude: last.lon).distance(from: l) < 50 { return }
        a.append(RoutePoint(t: l.timestamp, lat: l.coordinate.latitude, lon: l.coordinate.longitude))
        let cut = Date().addingTimeInterval(-30 * 86400)
        a.removeAll { $0.t < cut }
        if let d = try? JSONEncoder().encode(a) { try? d.write(to: url) }
    }
    static func clear() { try? FileManager.default.removeItem(at: url) }
    /// Gün gün (en yeni önce)
    static func days() -> [(day: Date, pts: [RoutePoint])] {
        let cal = Calendar.current
        let g = Dictionary(grouping: all()) { cal.startOfDay(for: $0.t) }
        return g.keys.sorted(by: >).map { ($0, g[$0]!.sorted { $0.t < $1.t }) }
    }
    static func km(_ p: [RoutePoint]) -> Double {
        guard p.count > 1 else { return 0 }
        var m = 0.0
        for i in 1..<p.count {
            m += CLLocation(latitude: p[i - 1].lat, longitude: p[i - 1].lon).distance(from: CLLocation(latitude: p[i].lat, longitude: p[i].lon))
        }
        return m / 1000
    }
}

@available(iOS 17.0, *)
struct RouteView: View {
    @Environment(\.dismiss) var dismiss
    @State private var days = RouteLog.days()
    @State private var sel = 0
    @State private var on = RouteLog.on
    @State private var askClear = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if days.isEmpty {
                    Spacer()
                    Image(systemName: "map").font(.system(size: 44)).foregroundColor(.gray)
                    Text("Henüz kayıt yok").font(.headline)
                    Text("\"Harita beni takip etsin\" ya da semt takibi açıkken gittiğin yerler burada gün gün görünür.")
                        .font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal, 30)
                    Spacer()
                } else {
                    Picker("Gün", selection: $sel) {
                        ForEach(days.indices, id: \.self) { i in Text(dayName(days[i].day)).tag(i) }
                    }.pickerStyle(.menu)
                    let p = days[min(sel, days.count - 1)].pts
                    let co = p.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
                    Map {
                        MapPolyline(coordinates: co).stroke(.blue, lineWidth: 5)
                        if let f = co.first { Annotation("Başlangıç", coordinate: f) { Circle().fill(.green).frame(width: 14, height: 14) } }
                        if let l = co.last { Annotation("Son", coordinate: l) { Circle().fill(.red).frame(width: 14, height: 14) } }
                    }
                    .mapStyle(.standard)
                    .frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    HStack {
                        Label(String(format: "%.1f km", RouteLog.km(p)).replacingOccurrences(of: ".", with: ","), systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                        Spacer()
                        Text("\(hm(p.first?.t)) – \(hm(p.last?.t))").foregroundColor(.gray)
                    }.font(.subheadline)
                }
                Toggle("Konumumu kaydet", isOn: $on).onChange(of: on) { _, v in RouteLog.on = v }
                Button("Geçmişi sil", role: .destructive) { askClear = true }.disabled(days.isEmpty)
            }
            .padding()
            .navigationTitle("Konum geçmişi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Kapat") { dismiss() } } }
            .confirmationDialog("Tüm konum geçmişi silinsin mi? Geri alınamaz.", isPresented: $askClear, titleVisibility: .visible) {
                Button("Sil", role: .destructive) { RouteLog.clear(); days = []; sel = 0 }
            }
        }
    }
    func dayName(_ d: Date) -> String {
        if Calendar.current.isDateInToday(d) { return "Bugün" }
        if Calendar.current.isDateInYesterday(d) { return "Dün" }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM EEEE"; return f.string(from: d)
    }
    func hm(_ d: Date?) -> String {
        guard let d = d else { return "" }
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d)
    }
}
