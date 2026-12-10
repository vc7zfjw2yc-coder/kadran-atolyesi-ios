import SwiftUI

/// Takvim işaretleri: fazla mesai, izin, nöbet… Kadrandaki aylık takvimde o gün renkli görünür. Design: Ali Kıyak
enum CalMarks {
    static let types: [(name: String, rgb: [Double])] = [
        ("Fazla mesai", [255, 150, 40]), ("İzin", [70, 210, 110]), ("Nöbet", [160, 110, 255]),
        ("Önemli", [255, 70, 80]), ("Doğum günü", [255, 110, 190]), ("Tatil", [70, 170, 255])
    ]
    static let key = "calMarks"
    static func df() -> DateFormatter { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f }
    static var all: [String: Int] {
        get { UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
    static func get(_ d: Date) -> Int? { all[df().string(from: d)] }
    static func set(_ d: Date, _ t: Int?) { var a = all; a[df().string(from: d)] = t; all = a }
    static func uiColor(_ t: Int) -> UIColor { let c = types[min(t, types.count - 1)].rgb; return UIColor(red: c[0] / 255, green: c[1] / 255, blue: c[2] / 255, alpha: 1) }
    static func color(_ t: Int) -> Color { Color(uiColor(t)) }
    /// Bugünden sonraki işaretler, tarih sırasıyla
    static func upcoming() -> [(Date, Int)] {
        let f = df(), today = Calendar.current.startOfDay(for: Date())
        var out: [(Date, Int)] = []
        for (k, v) in all { if let d = f.date(from: k), d >= today { out.append((d, v)) } }
        return out.sorted { $0.0 < $1.0 }
    }
}

struct CalMarksView: View {
    @ObservedObject var m: Model
    @State var day = Date()
    @State var type = 0
    @State var rev = 0
    let acc = Color(red: 0.49, green: 0.4, blue: 1)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            DatePicker("Gün", selection: $day, displayedComponents: .date)
                .datePickerStyle(.graphical).tint(acc)
                .environment(\.locale, Locale(identifier: "tr_TR"))
            Text("Ne var?").font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], spacing: 8) {
                ForEach(0..<CalMarks.types.count, id: \.self) { i in
                    HStack(spacing: 6) {
                        Circle().fill(CalMarks.color(i)).frame(width: 12, height: 12)
                        Text(CalMarks.types[i].name).font(.subheadline)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8).frame(maxWidth: .infinity)
                    .background(Capsule().fill(type == i ? CalMarks.color(i).opacity(0.3) : Color(white: 0.14)))
                    .overlay(Capsule().stroke(type == i ? CalMarks.color(i) : .clear, lineWidth: 1.5))
                    .onTapGesture { type = i }
                }
            }
            HStack {
                Button("Ekle") { CalMarks.set(day, type); rev += 1 }.buttonStyle(Pill(fill: acc))
                if CalMarks.get(day) != nil { Button("Bu günü temizle") { CalMarks.set(day, nil); rev += 1 }.buttonStyle(Pill()) }
            }
            let up = CalMarks.upcoming()
            if !up.isEmpty {
                Text("Yaklaşanlar").font(.headline)
                ForEach(up.prefix(12), id: \.0) { e in
                    HStack {
                        Circle().fill(CalMarks.color(e.1)).frame(width: 10, height: 10)
                        Text({ let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM EEEE"; return f.string(from: e.0) }())
                        Spacer()
                        Text(CalMarks.types[min(e.1, CalMarks.types.count - 1)].name).foregroundColor(.gray)
                        Button { CalMarks.set(e.0, nil); rev += 1 } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.gray) }
                    }
                    .font(.subheadline)
                }
            }
            Text("İşaretli günler \"Takvimli yığın\" kadranındaki takvimde renkli görünür. Ekledikten sonra Saate gönder'e bas.").font(.footnote).foregroundColor(.gray)
        }
        .id(rev)
    }
}
