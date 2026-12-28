import SwiftUI

/// Saatteki sporların numarasını bulma: numara saatte açılır, kullanıcı ekranda gördüğü adı seçer. Bir kez yapılır. Design: Ali Kıyak
final class SportFinder: ObservableObject {
    static let shared = SportFinder()
    enum Step { case idle, sending, shown, silent }
    @Published private(set) var step = Step.idle
    @Published private(set) var found: [Int: Int] = SportFinder.saved
    @Published var number = max(3, UserDefaults.standard.integer(forKey: "sportNext")) { didSet { UserDefaults.standard.set(number, forKey: "sportNext") } }
    static let most = 200

    private static var saved: [Int: Int] {
        let d = UserDefaults.standard.dictionary(forKey: "sportCodes") as? [String: Int] ?? [:]
        return Dictionary(uniqueKeysWithValues: d.compactMap { k, v in Int(k).map { ($0, v) } })
    }
    /// Türün saatteki numarası: bulunan, yoksa kayıtlardan bilinen
    static func code(_ type: Int) -> UInt8? { shared.found[type].map { UInt8(max(1, min(255, $0))) } ?? WatchSport.codes[type] }
    /// Bilinen numaralar atlanır
    static func next(_ n: Int, used: Set<Int>) -> Int {
        var k = n + 1
        while used.contains(k), k < most { k += 1 }
        return min(most, k)
    }
    private var used: Set<Int> { Set(found.values).union(WatchSport.codes.values.map { Int($0) }) }
    private func quick(_ type: UInt8, _ p: [UInt8], left: Int = 20) {
        Model.shared.up.quick(0x6e, type, p) { ok in
            if !ok, left > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.quick(type, p, left: left - 1) } }
        }
    }
    func show() {
        guard let id = Model.shared.deviceId, !WorkoutTracker.shared.on, !Coach.active, !FaceAlert.active else { return }
        WatchSport.finding = true; step = .sending
        Model.shared.up.keep(id: id)
        quick(0x71, WatchSport.startPacket(UInt8(max(1, min(255, number)))))
        let n = number
        DispatchQueue.main.asyncAfter(deadline: .now() + 7) { if self.step == .sending, self.number == n { self.step = .silent } }
    }
    func heard() { if step == .sending || step == .silent { step = .shown } }
    /// Saatteki egzersizi kapatır
    func close() {
        guard step != .idle else { return }
        let open = step == .shown
        step = .idle
        if open {
            quick(0x71, WatchSport.statePacket(2))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.quick(0x70, [0]) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.quick(0x71, WatchSport.statePacket(3)) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if self.step == .idle { WatchSport.finding = false } }
    }
    /// type nil: listede yok
    func answer(_ type: Int?) {
        if let t = type { found[t] = number; save() }
        close(); number = SportFinder.next(number, used: used)
    }
    func forget(_ type: Int) { found[type] = nil; save() }
    private func save() { UserDefaults.standard.set(Dictionary(uniqueKeysWithValues: found.map { (String($0.key), $0.value) }), forKey: "sportCodes") }
}

struct SportFinderPage: View {
    @ObservedObject private var f = SportFinder.shared
    init() {}
    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10, content: v).padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    private var missing: [Int] { Workout.names.indices.filter { SportFinder.code($0) == nil } }
    @ViewBuilder private var ask: some View {
        switch f.step {
        case .idle: Button("Saatte aç") { f.show() }.buttonStyle(Pill(fill: ContentView.violet)).disabled(Model.shared.deviceId == nil)
        case .sending: Text("Saatte açılıyor…").foregroundColor(.gray)
        case .silent:
            Text("Saat bu numarayı açmadı.").foregroundColor(.orange)
            Button("Sonraki numara") { f.answer(nil) }.buttonStyle(Pill(fill: ContentView.violet))
        case .shown:
            Text("Saatte hangi spor açıldı?").font(.headline)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(missing, id: \.self) { i in Button(Workout.names[i]) { f.answer(i) }.buttonStyle(Pill()) }
            }
            Button("Başka bir spor, sonraki numara") { f.answer(nil) }.buttonStyle(Pill(fill: ContentView.violet))
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Numarayı saatte aç, saatin ekranında yazan sporu seç. Uygulama onu hatırlar ve sıradaki numaraya geçer. Saatte kısa kayıtlar oluşabilir.").font(.subheadline).foregroundColor(.gray)
                if missing.isEmpty { box { Text("Bütün sporların numarası bulundu.") } } else {
                    box {
                        Stepper("Numara \(f.number)", value: $f.number, in: 1...SportFinder.most).disabled(f.step != .idle)
                        ask
                    }
                }
                box {
                    ForEach(Workout.names.indices, id: \.self) { i in
                        HStack {
                            Label(Workout.names[i], systemImage: Workout.icons[i])
                            Spacer()
                            if let n = SportFinder.code(i) { Text("\(n)").foregroundColor(.gray) } else { Text("Aranıyor").foregroundColor(.orange) }
                            if f.found[i] != nil { Button { f.forget(i) } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.gray) }.accessibilityLabel("Numarayı unut") }
                        }.frame(minHeight: 34)
                    }
                }
            }.padding(18)
        }
        .background(Color.uiPage.ignoresSafeArea())
        .navigationTitle("Saatteki sporlar").navigationBarTitleDisplayMode(.inline)
        .onDisappear { f.close() }
    }
}
