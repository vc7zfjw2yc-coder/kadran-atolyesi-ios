import SwiftUI

/// Yüklemesiz şeridin yeri, renkleri ve uyarıları. Design: Ali Kıyak
struct StripEditor: View {
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    @State private var pic: UIImage?
    @State private var area: CGRect?          // şeridin kadrandaki yeri (410 x 502)
    @State private var drag: CGSize = .zero
    @State private var alerts = StripAlert.enabled
    @State private var ink = StripLook.ink
    @State private var panel = StripLook.panel
    @State private var times = StripAlert.medicine
    @State private var plan = StripAlert.plan
    @State private var rings: [String: Bool] = Dictionary(uniqueKeysWithValues: StripAlert.allCases.map { ($0.rawValue, $0.ring) })
    @State private var show = 8
    @State private var changed = false
    @State private var turn = 0
    @State private var trying = ""
    @State private var due = StripAlert.due() != nil
    @State private var lead = CalAlert.lead
    @State private var denied = StripAlert.enabled.contains(.takvim) && !CalAlert.allowed
    @State private var names: [String] = []
    var low = false   // denetim resmi: yalnız alt yarı
    private let k: CGFloat = 0.46   // ön izleme üstte sabit durur, listeye yer kalsın
    private var peak: Bool { Gallery.name(m.d.template) == PeakFace.name }

    private func draw() {
        let d = m.d, ph = m.photo, at = show
        turn += 1
        let my = turn
        DispatchQueue.global(qos: .userInitiated).async {
            HideTimer.show = at
            let L = Renderer.layout(d, photo: ph), p = UIImage(cgImage: Renderer.compose(L).cgImage)
            HideTimer.show = nil
            let live = HideTimer.names(in: L).filter { $0 != "Sayaç" }
            let it = L.items.first { $0.tag == HideTimer.tag && $0.type == LiveText.typeCity && [HideStrip.big.H, HideStrip.small.H].contains($0.dh) }
            let r = it.map { CGRect(x: $0.x, y: $0.y, width: $0.dw, height: $0.dh) }
            DispatchQueue.main.async { if my == turn { pic = p; area = r; names = live; drag = .zero } }
        }
    }
    private func save() { changed = true; draw() }

    private var preview: some View {
        ZStack(alignment: .topLeading) {
            Color.black
            if let p = pic { Image(uiImage: p).resizable() }
            if let b = area {
                RoundedRectangle(cornerRadius: 12).stroke(ContentView.violet, style: StrokeStyle(lineWidth: 2.5, dash: drag == .zero ? [] : [6, 4]))
                    .frame(width: b.width * k + 6, height: b.height * k + 6).contentShape(Rectangle())
                    .offset(x: b.minX * k - 3 + drag.width, y: b.minY * k - 3 + drag.height)
                    .gesture(DragGesture(minimumDistance: 2).onChanged { drag = $0.translation }.onEnded { g in
                        HideStrip.setPlace(m.d.template, (Int(b.minX + g.translation.width / k), Int(b.minY + g.translation.height / k)))
                        save()
                    })
            }
        }
        .frame(width: 410 * k, height: 502 * k).clipShape(RoundedRectangle(cornerRadius: 43)).frame(maxWidth: .infinity)
    }
    private func dots(_ title: String, _ list: [(String, UIColor)], _ now: Int, own: Bool, _ set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 16, weight: .semibold))
            HStack(spacing: 8) {
                chip("Otomatik", now == -1) { set(-1) }
                if own { chip("Sayacın rengi", now == -2) { set(-2) } }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 10) {
                ForEach(list.indices, id: \.self) { i in
                    Button { set(i) } label: {
                        Circle().fill(Color(uiColor: list[i].1)).frame(width: 36, height: 36).overlay(Circle().stroke(Color.uiInk.opacity(0.18)))
                            .padding(4).overlay(Circle().stroke(now == i ? ContentView.violet : .clear, lineWidth: 3))
                    }.buttonStyle(.plain).accessibilityLabel(list[i].0)
                }
            }
        }
    }
    private func chip(_ t: String, _ on: Bool, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            Text(t).font(.system(size: 15, weight: .medium)).foregroundColor(on ? .white : .uiInk).padding(.horizontal, 14).frame(height: 36).background(Capsule().fill(on ? ContentView.violet : Color.tone(0.18)))
        }.buttonStyle(.plain)
    }
    private func alertRow(_ a: StripAlert) -> some View {
        let on = Binding<Bool>(get: { alerts.contains(a) }, set: { v in
            alerts = StripAlert.listed.filter { $0 == a ? v : alerts.contains($0) }
            StripAlert.enabled = alerts; if a == .ilac { StripAlert.scheduleMedicine() }
            if a == .takvim { if v { CalAlert.ask { ok in denied = !ok } } else { CalAlert.refresh() } }
            if v, let i = HideTimer.alerts.firstIndex(of: a) { show = HideTimer.cityMax + i } else { show = 8 }
            save()
        })
        return VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: on) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: a.symbols[0]).foregroundColor(Color(uiColor: a.tint)).frame(width: 26).padding(.top, 2)
                    VStack(alignment: .leading, spacing: 2) { Text(a.name).font(.system(size: 16, weight: .medium)); Text(a.note).font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true) }
                }
            }.tint(ContentView.violet)
            if alerts.contains(a) {
                HStack(spacing: 8) {
                    if a.canRing { chip(rings[a.rawValue] == true ? "Sesli" : "Sessiz", rings[a.rawValue] == true) { let v = !(rings[a.rawValue] ?? true); rings[a.rawValue] = v; a.ring = v } }
                    if LiveText.onFace.slots.contains(a.key) { chip("Saatte dene", false) {
                        a.test(); trying = a.rawValue
                        DispatchQueue.main.asyncAfter(deadline: .now() + 25) { if trying == a.rawValue { trying = "" } }
                    } }
                }.padding(.leading, 38)
                if trying == a.rawValue { Text("Bu bir deneme. Saatte 20 saniye durur, sonra kalkar.").font(.footnote).foregroundColor(ContentView.violet).padding(.leading, 38) }
                if a == .ilac { medicine }
                if a == .takvim {
                    Picker("Ne kadar önce", selection: $lead) { ForEach([15, 30, 60], id: \.self) { Text("\($0) dk önce").tag($0) } }.pickerStyle(.segmented).padding(.leading, 38)
                        .onChange(of: lead) { v in CalAlert.lead = v }
                    if denied { Text("Takvim izni kapalı. iPhone Ayarlar › Kadran Atölyesi › Takvimler'den tam erişim ver.").font(.footnote).foregroundColor(.orange).padding(.leading, 38) }
                }
            }
        }
    }
    /// Açık olduğu hâlde saatteki kadrana konmamış uyarılar
    private var missing: String { StripAlert.listed.filter { alerts.contains($0) && !LiveText.onFace.slots.contains($0.key) }.map { $0.name }.joined(separator: ", ") }
    private var medicine: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(times.indices, id: \.self) { i in
                HStack {
                    DatePicker("Saat \(i + 1)", selection: Binding(get: { Calendar.current.date(bySettingHour: times[i] / 60, minute: times[i] % 60, second: 0, of: Date()) ?? Date() }, set: { d in
                        let c = Calendar.current.dateComponents([.hour, .minute], from: d); times[i] = (c.hour ?? 0) * 60 + (c.minute ?? 0); keep()
                    }), displayedComponents: .hourAndMinute)
                    Button { times.remove(at: i); keep() } label: { Image(systemName: "minus.circle.fill").font(.system(size: 21)).foregroundColor(Color(red: 1, green: 0.38, blue: 0.34)) }.buttonStyle(.plain).accessibilityLabel("Sil")
                }
            }
            if due { chip("İlacı aldım", true) { StripAlert.taken(); due = false } }
            if !plan.isEmpty {
                Text("Araçlarım'dan \(plan.count) ilaç aktarıldı. İlaç günü, saatinde yarım saat çıkar. Saat ya da gün değişirse yeniden aktar.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                chip("Aktarılanı kaldır", false) { StripAlert.plan = []; plan = [] }
            }
            if times.count < 4 { chip("İlaç saati ekle", false) { times.append(540); keep() } }
        }.padding(.leading, 38)
    }
    private func keep() { StripAlert.medicine = times; StripAlert.scheduleMedicine() }

    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 16, content: v).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
            if !low { preview.padding(.vertical, 10) }
            ScrollView {
                VStack(spacing: 16) {
                    Text(area != nil ? "Şeridi parmağınla sürükle. Saat, pil gibi canlı bir öğenin üstüne gelirse en yakın boş yere oturur." : peak ? "Gece dağı'nda sayaç dağın yerinde durur, yeri değişmez." : "Bu kadranda şeride yer yok.")
                        .font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                    if area != nil, HideStrip.place(m.d.template) != nil { chip("Yeri otomatik olsun", false) { HideStrip.setPlace(m.d.template, nil); save() } }
                    if !low { AnyView(box {
                        dots("Yazı rengi", StripLook.inks, ink, own: true) { v in ink = v; StripLook.ink = v; show = 8; save() }
                        if !peak { dots("Zemin rengi", StripLook.panels, panel, own: false) { v in panel = v; StripLook.panel = v; save() } }
                        Text("Otomatikte zemin şeridin durduğu yere, yazı kadranın öne çıkan rengine uyar. Uyarıların kendi rengi değişmez.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                    }) }
                    AnyView(box {
                        Text("Kadranda çıkacak uyarılar").font(.system(size: 16, weight: .semibold))
                        if WayFinder.inFace { Text("Arabanın yönü açık: kadranda uyarılardan yalnız pil çıkar. Araçlar › Yön bul'dan kapatabilirsin.").font(.footnote).foregroundColor(.orange) }
                        else if HideTimer.ready, !missing.isEmpty { Text("Saatteki kadranda olmayan: \(missing). \"Kadranı saate gönder\"e bas; yine yazıyorsa dosyaya sığmamıştır.").font(.footnote).foregroundColor(.orange) }
                        ForEach(StripAlert.listed) { a in AnyView(alertRow(a)) }
                        if alerts.count > 6 { Text("Kadrana en çok 6 uyarı sığar, listenin sonundaki kadranda çıkmaz.").font(.footnote).foregroundColor(.orange) }
                        Text((names.isEmpty ? "Bütün sayaçlarda \"Sayaç\" yazar." : "Adı yazılacak sayaçlar: " + names.joined(separator: ", ") + ". Öbürlerinde \"Sayaç\" yazar.") + " Her açık uyarı bir addan yer alır.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                    })
                    Button { m.send(); changed = false } label: {
                        Text(m.busy ? "Gönderiliyor…" : "Kadranı saate gönder").font(.system(size: 18, weight: .semibold)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 54)
                            .background(RoundedRectangle(cornerRadius: 17).fill(m.busy || m.deviceId == nil ? Color.gray : ContentView.violet))
                    }.buttonStyle(.plain).disabled(m.busy || m.deviceId == nil)
                    Text(m.busy || !changed && !m.status.isEmpty ? m.status : "Değişiklikler kadranı bir kez gönderince saate geçer.").font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                }.padding(18)
            }
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle("Yüklemesiz şerit").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }.navigationViewStyle(.stack).onAppear { draw() }
    }
}
