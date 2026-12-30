import HealthKit
import SwiftUI

/// Saatten okunan nabız, uyku ve oksijeni Apple Sağlık'a yazar. Okumaz, yalnız yazar. Yönetici: Ali Kıyak
/// Apple izni (HealthKit) yalnız "Saglik" kurulumunda var; ötekinde bölüm hiç görünmez.
final class AppleHealth: ObservableObject {
    static let shared = AppleHealth()
    /// Kurulum paketine yazılan işaret (ios.yml)
    static var built: Bool { Bundle.main.object(forInfoDictionaryKey: "KadranSaglik") as? Bool ?? false }
    private var ud: UserDefaults { .standard }
    private let store = HKHealthStore()
    private let heart = HKQuantityType(.heartRate), oxygen = HKQuantityType(.oxygenSaturation), sleep = HKCategoryType(.sleepAnalysis)
    private var saving = false
    @Published var note = UserDefaults.standard.string(forKey: "ahNote") ?? ""
    @Published var bad = false
    @Published var on = UserDefaults.standard.bool(forKey: "ahOn")

    private func tell(_ t: String, _ wrong: Bool) { note = t; bad = wrong; ud.set(t, forKey: "ahNote"); if wrong { Model.keepLog("Apple Sağlık: " + t) } }

    func set(_ v: Bool) {
        on = v; ud.set(v, forKey: "ahOn")
        guard v else { tell("", false); return }
        guard HKHealthStore.isHealthDataAvailable() else { off("Bu telefonda Apple Sağlık yok."); return }
        tell("İzin isteniyor…", false)
        store.requestAuthorization(toShare: [heart, oxygen, sleep], read: []) { _, e in
            DispatchQueue.main.async {
                if let e = e { self.off("Apple bu kurulumda izin vermedi: " + e.localizedDescription); return }
                // son bir gün de yazılır ki sonucu hemen görünsün
                self.ud.set(Date().addingTimeInterval(-86400), forKey: "ahSince")
                self.sync()
            }
        }
    }
    private func off(_ t: String) { on = false; ud.set(false, forKey: "ahOn"); tell(t, true) }

    /// Saatten her veri alınışında çağrılır; yalnız yeni kayıtlar gider
    func sync() {
        guard Self.built, on, !saving, let since = ud.object(forKey: "ahSince") as? Date else { return }
        let from = max(since, Date().addingTimeInterval(-3 * 86400)), now = Date()
        let sent = Set(ud.stringArray(forKey: "ahDone") ?? [])
        func may(_ t: HKObjectType) -> Bool { store.authorizationStatus(for: t) == .sharingAuthorized }
        guard may(heart) || may(oxygen) || may(sleep) else { tell("İzin kapalı. Sağlık uygulamasında profil resmin › Uygulamalar › Kadran Atölyesi'nden aç.", true); return }
        var out: [HKObject] = [], keys: [String] = [], n = (0, 0, 0)
        func key(_ k: String, _ t: Date) -> String { k + String(Int(t.timeIntervalSince1970)) }
        func meta(_ k: String) -> [String: Any] { [HKMetadataKeySyncIdentifier: "kadran." + k, HKMetadataKeySyncVersion: 1] }
        if may(heart) {
            for r in HealthLog.heart where r.t >= from && r.t <= now && r.bpm >= 30 && r.bpm <= 230 {
                let k = key("n", r.t); if sent.contains(k) { continue }
                out.append(HKQuantitySample(type: heart, quantity: HKQuantity(unit: HKUnit.count().unitDivided(by: .minute()), doubleValue: Double(r.bpm)), start: r.t, end: r.t, metadata: meta(k)))
                keys.append(k); n.0 += 1
            }
        }
        if may(oxygen) {
            for r in HealthLog.body where r.t >= from && r.t <= now && r.spo2 >= 70 && r.spo2 <= 100 {
                let k = key("o", r.t); if sent.contains(k) { continue }
                out.append(HKQuantitySample(type: oxygen, quantity: HKQuantity(unit: .percent(), doubleValue: Double(r.spo2) / 100), start: r.t, end: r.t, metadata: meta(k)))
                keys.append(k); n.2 += 1
            }
        }
        if may(sleep) {
            // evrenin bitişi bir sonraki kayıttır; o gelmeden evre yazılmaz
            let a = HealthLog.sleep
            for (i, r) in a.enumerated() where r.t >= from && i + 1 < a.count {
                let end = a[i + 1].t, stage: HKCategoryValueSleepAnalysis
                switch r.stage { case 0: stage = .asleepDeep; case 1: stage = .asleepCore; case 2: stage = .awake; case 5: stage = .asleepREM; default: continue }
                guard end > r.t, end <= now, end.timeIntervalSince(r.t) < 4 * 3600 else { continue }
                let k = key("u", r.t); if sent.contains(k) { continue }
                out.append(HKCategorySample(type: sleep, value: stage.rawValue, start: r.t, end: end, metadata: meta(k)))
                keys.append(k); n.1 += 1
            }
        }
        guard !out.isEmpty else { if note.isEmpty || note.hasPrefix("İzin") { tell("Açık. Saatten yeni kayıt gelince yazılacak.", false) }; return }
        saving = true
        store.save(out) { ok, e in
            DispatchQueue.main.async {
                self.saving = false
                guard ok else { self.tell("Yazılamadı: " + (e?.localizedDescription ?? "bilinmeyen hata"), true); return }
                // dört günden eski işaretler atılır
                let old = Int(Date().addingTimeInterval(-4 * 86400).timeIntervalSince1970)
                self.ud.set(Array(sent.union(keys)).filter { (Int($0.dropFirst()) ?? 0) > old }, forKey: "ahDone")
                let parts = [(n.0, "nabız"), (n.1, "uyku"), (n.2, "oksijen")].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
                self.tell("Son yazılan " + HealthUI.hm(Date()) + ": " + parts, false)
                Model.keepLog("Apple Sağlık'a yazıldı: " + parts)
            }
        }
    }
}

/// Sağlık sayfasındaki tek satır
struct AppleHealthRow: View {
    @ObservedObject private var h = AppleHealth.shared
    var body: some View {
        if AppleHealth.built {
            VStack(alignment: .leading, spacing: 6) {
                Toggle(isOn: Binding(get: { h.on }, set: { h.set($0) })) {
                    Label("Apple Sağlık'a yaz", systemImage: "heart.text.square.fill").font(.headline).foregroundColor(HealthUI.ink)
                }.tint(HealthUI.red)
                Text(h.note.isEmpty ? "Nabız, uyku ve oksijen Apple Sağlık'a da gider." : h.note).font(.subheadline).foregroundColor(h.bad ? .orange : HealthUI.sub).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg)).padding(.horizontal, 16).padding(.top, 14)
        }
    }
}
