import SwiftUI

/// Sağlık kartının içindeki ayarlar: ölçümü aç/kapat, sıklık ve nabız uyarısı. Değişen ayar hemen saate gider. Yönetici: Ali Kıyak
struct MeasureSettings: View {
    let kind: MeasureView.Kind
    @StateObject private var p = WatchPrefs()
    @AppStorage("hrEvery") private var lastEvery = 60
    init(kind: MeasureView.Kind) { self.kind = kind }

    private var waiting: Bool { p.note.hasSuffix("…") }
    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(spacing: 0, content: v).padding(.horizontal, 16).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
    }
    private func pick(_ t: String, _ now: Int, _ list: [Int], _ name: @escaping (Int) -> String, _ set: @escaping (Int) -> Void) -> some View {
        let all: [Int] = list.contains(now) ? list : (list + [now]).sorted()
        return HStack {
            Text(t).foregroundColor(.uiInk).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Picker(t, selection: Binding(get: { now }, set: { set($0) })) { ForEach(all, id: \.self) { Text(name($0)).tag($0) } }.labelsHidden().tint(kind.color)
        }.frame(minHeight: 48)
    }
    private func toggle(_ t: String, _ now: Bool, _ set: @escaping (Bool) -> Void) -> some View {
        Toggle(t, isOn: Binding(get: { now }, set: { set($0) })).tint(kind.color).frame(minHeight: 48)
    }
    private func every(_ n: Int) { p.set({ $0.every = n }, 0x5c, [UInt8(n)]) }
    private func alarm(_ hi: Int, _ lo: Int) { p.set({ $0.high = hi; $0.low = lo }, 0x5d, [UInt8(hi), UInt8(lo), 1]) }

    @ViewBuilder private var heart: some View {
        box {
            toggle("Otomatik nabız", p.v.every > 0) { on in
                if !on { lastEvery = max(5, p.v.every) }
                every(on ? lastEvery : 0)
            }
            if p.v.every > 0 {
                Divider()
                pick("Ne sıklıkta", p.v.every, [5, 10, 15, 30, 60], { "\($0) dakikada bir" }) { every($0) }
            }
        }
        box {
            pick("Yüksek nabız uyarısı", p.v.high, [120, 130, 140, 150, 160, 170, 180, 190, 255], { $0 == 255 ? "Kapalı" : "\($0) üstü" }) { alarm($0, p.v.low) }
            Divider()
            pick("Düşük nabız uyarısı", p.v.low, [0, 40, 50], { $0 == 0 ? "Kapalı" : "\($0) altı" }) { alarm(p.v.high, $0) }
        }
    }
    private var hint: String {
        kind == .heart ? "Sık ölçüm saatin pilini daha çabuk bitirir. Kapatınca eski ölçümler silinmez."
            : "Ölçüm sıklığını saat kendi belirler. Kapalıyken saatten elle ölçebilirsin. Eski ölçümler silinmez."
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ayarlar").font(.headline).foregroundColor(.uiInk)
            if p.known {
                Group {
                    switch kind {
                    case .heart: AnyView(heart)
                    case .oxygen: AnyView(box { toggle("Otomatik SpO2", p.v.oxygen) { on in p.flag(WatchPrefs.oxygenKey, on) { $0.oxygen = on } } })
                    case .stress: AnyView(box { toggle("Otomatik stres", p.v.stress) { on in p.flag(WatchPrefs.stressKey, on) { $0.stress = on } } })
                    }
                }.disabled(waiting)
                Text(hint).font(.footnote).foregroundColor(.gray)
            } else if !waiting {
                Button("Saatten ayarları oku") { p.read() }.buttonStyle(Pill())
            }
            if !p.note.isEmpty { Text(p.note).font(.footnote).foregroundColor(waiting || p.note == "Saate gönderildi." ? .gray : .orange) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { if CommandLine.arguments.contains("-sayfa") { p.known = true; p.v.high = 130; p.v.low = 50 } else if !p.known, !waiting { p.read() } }
    }
}

/// Uyku kartının ayarı: saatte uykuyu kapatan bir komut bilinmiyor, yalnız sabah gelen özet
struct SleepSettings: View {
    @AppStorage("sSleepSum") private var on = false
    init() {}
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ayarlar").font(.headline).foregroundColor(.uiInk)
            Toggle("Sabah uyku özeti", isOn: $on).tint(HealthUI.blue).frame(minHeight: 48).padding(.horizontal, 16).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
            Text("Sabah dün geceki uykunu saate mesaj olarak yollar. Uyku ölçümünü kapatmaz.").font(.footnote).foregroundColor(.gray)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
