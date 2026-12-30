import SwiftUI

/// Araçlar › Kr saat ve QCY saat: kadran seçme ve gönderme. Yönetici: Ali Kıyak
struct KrView: View {
    @Environment(\.dismiss) private var dismiss
    private let model: KrModel
    @ObservedObject private var link: KrLink
    @AppStorage private var autoWx: Bool
    @AppStorage private var autoDial: Bool
    @State private var pics: [Int: UIImage] = [:]
    @State private var face: KrFace
    @State private var showLog = false
    private let accent = Color(red: 0.42, green: 0.30, blue: 0.96)

    init(_ m: KrModel) {
        model = m
        _link = ObservedObject(wrappedValue: KrLink.of(m))
        _autoWx = AppStorage(wrappedValue: true, m.key("WxAuto"))
        _autoDial = AppStorage(wrappedValue: true, m.key("DialAuto"))
        let saved = m.faces.first { $0.rawValue == UserDefaults.standard.integer(forKey: m.key("Face")) }
        _face = State(initialValue: saved ?? m.faces[0])
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    title("Saat")
                    if link.found.isEmpty {
                        HStack(spacing: 10) { ProgressView(); Text("\(model.title) aranıyor. Ekranını açıp telefona yaklaştır.").font(.subheadline).foregroundColor(.gray) }
                    }
                    ForEach(link.found) { f in
                        Button { link.pick(f) } label: {
                            HStack {
                                Image(systemName: link.chosen == f.id ? "checkmark.circle.fill" : "circle").foregroundColor(link.chosen == f.id ? accent : .gray)
                                Text(f.name).font(.system(size: 17, weight: .medium)).foregroundColor(.primary)
                                Spacer()
                            }
                            .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13))).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).disabled(link.busy)
                    }

                    title("Kadran")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 18) { ForEach(model.faces) { f in card(f) } }

                    if face == .kMark || face == .qMark { KrMarkCard(face) { redraw() } }
                    if face == .kNum || face == .qNum { KrNumCard(model: model, accent: accent) { redraw() } }
                    title("Simgeler: \(face.name)")
                    KrIconCard(face: face, accent: accent) { redraw() }

                    Button { link.send(face) } label: {
                        Text(link.busy ? "Gönderiliyor…" : model == .kr ? "Kr'ye gönder" : "QCY'ye gönder").font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 52).background(RoundedRectangle(cornerRadius: 17).fill(link.busy || link.chosen == nil ? Color.gray : accent))
                    }
                    .disabled(link.busy || link.chosen == nil)
                    if let p = link.progress { ProgressView(value: p).tint(accent) }
                    if !link.status.isEmpty {
                        Text(link.status).font(.subheadline.weight(.medium)).foregroundColor(link.failed ? .red : .primary).fixedSize(horizontal: false, vertical: true)
                    }

                    title("Hava")
                    VStack(alignment: .leading, spacing: 12) {
                        Button { link.sendWeather() } label: {
                            Text("Yalnız havayı gönder").font(.system(size: 16, weight: .semibold)).foregroundColor(link.busy || link.chosen == nil ? .gray : accent)
                                .frame(maxWidth: .infinity).frame(height: 46).background(RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.13)))
                        }
                        .disabled(link.busy || link.chosen == nil)
                        Toggle("Havayı kendiliğinden güncelle", isOn: $autoWx).tint(accent).font(.subheadline)
                        Toggle("Kadranı da kendiliğinden yenile", isOn: $autoDial).tint(accent).font(.subheadline)
                        Text("Semt, gökyüzü ya da tahmin değişince son gönderdiğin kadran yeniden yüklenir, en fazla saatte bir. Saat yakında, uygulama arkada açık olmalı.").font(.footnote).foregroundColor(.gray)
                        Text(lastWx).font(.footnote).foregroundColor(.gray)
                    }
                    .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13)))

                    Text("Gönderirken bu sayfayı kapatma. Yeni gönderdiğin kadran eskisinin yerine geçer. Semt adı ve gökyüzü gönderdiğin andaki halidir. KS Pro bundan etkilenmez.")
                        .font(.footnote).foregroundColor(.gray)
                    if !link.log.isEmpty {
                        DisclosureGroup("Kayıt", isExpanded: $showLog) {
                            Text(link.log.joined(separator: "\n")).font(.system(size: 12, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled).padding(.top, 6)
                        }
                        .font(.subheadline)
                    }
                    Text("Yönetici: Ali Kıyak").font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity)
                }
                .padding(18)
            }
            .navigationTitle(model == .kr ? "Kr saat" : "QCY saat").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() }.disabled(link.busy) } }
        }
        .navigationViewStyle(.stack)
        .interactiveDismissDisabled(link.busy)
        .onAppear {
            link.start()
            DispatchQueue.global(qos: .userInitiated).async {
                for f in model.faces {
                    let im = UIImage(cgImage: f.make().preview.cgImage)
                    DispatchQueue.main.async { pics[f.rawValue] = im }
                }
            }
        }
        .onDisappear { link.stop() }
        .onChange(of: link.busy) { b in UIApplication.shared.isIdleTimerDisabled = b }   // gönderirken ekran kapanmasın
    }

    private func redraw() {
        let f = face
        DispatchQueue.global(qos: .userInitiated).async {
            let im = UIImage(cgImage: f.make().preview.cgImage)
            DispatchQueue.main.async { pics[f.rawValue] = im }
        }
    }

    private var lastWx: String {
        let d = UserDefaults.standard
        guard let at = d.object(forKey: model.key("WxAt")) as? Date else { return "Hava henüz gönderilmedi. İlk gönderimden sonra uygulama havayı yeniledikçe saate de gönderir." }
        return "Son gönderim: \(DateFormatter.localizedString(from: at, dateStyle: .short, timeStyle: .short)), \(d.string(forKey: model.key("WxText")) ?? "")"
    }

    private func title(_ t: String) -> some View { Text(t).font(.system(size: 15, weight: .semibold)).foregroundColor(.gray) }

    private func card(_ f: KrFace) -> some View {
        let shape = RoundedRectangle(cornerRadius: model == .kr ? 200 : 24, style: .continuous), ring = RoundedRectangle(cornerRadius: model == .kr ? 220 : 29, style: .continuous)
        return Button { face = f; UserDefaults.standard.set(f.rawValue, forKey: model.key("Face")) } label: {
            VStack(spacing: 7) {
                ZStack {
                    shape.fill(Color.black)
                    if let im = pics[f.rawValue] { Image(uiImage: im).resizable().scaledToFit().clipShape(shape) } else { ProgressView().tint(.white) }
                }
                .aspectRatio(CGFloat(model.w) / CGFloat(model.h), contentMode: .fit).padding(5)
                .overlay(ring.stroke(face == f ? accent : Color.gray.opacity(0.3), lineWidth: face == f ? 4 : 1.5))
                Text(f.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.primary)
                Text(f.info).font(.caption).foregroundColor(.gray).multilineTextAlignment(.center)
            }
        }
        .buttonStyle(.plain).disabled(link.busy).frame(maxWidth: .infinity)
    }
}

/// Denetim: iki Kr kadranının resmi ve saate gidecek dosyası
extension FaceCheck {
    static func kr(_ lines: inout [String], _ dir: URL) {
        let days = [KrWeather.Day(code: 3, hi: 4, lo: -5)] + (0..<6).map { KrWeather.Day(code: 71, hi: $0, lo: -$0) }
        for k in KrWeather.packets(code: 61, now: -2, days: days) { lines.append("KRHAVA|" + k.map { String(format: "%02X", $0) }.joined()) }
        if CommandLine.arguments.contains("-yalnizKr") {   // örnek hava: tek haneli derece, yağmur, tahminler
            let u = UserDefaults.standard, dow = Templates.now().dow
            u.set(61, forKey: "cCode"); u.set(8, forKey: "cTemp"); u.set(3, forKey: "dLo"); u.set(9, forKey: "dHi"); u.set(64, forKey: "xHum"); u.set(["08:04", "08:04"], forKey: "xRise"); u.set(["17:26", "17:27"], forKey: "xSet")
            u.set([[61, 9, 3, dow], [61, 8, 2, (dow + 1) % 7], [3, 6, 3, (dow + 2) % 7], [0, 11, 1, (dow + 3) % 7], [71, -2, -8, (dow + 4) % 7]], forKey: "xFc")
        }
        mark(&lines, dir); num(&lines, dir)
        for f in KrFace.allCases {
            let m = f.make()
            lines.append("KR|\(f.name)|bayt=\(m.file.count)|sorun=\(KrDial.problem(m.file, f.model) ?? "yok")")
            if let png = UIImage(cgImage: m.preview.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-kr-\(f.rawValue).png")) }
            try? m.file.write(to: dir.appendingPathComponent("zz-kr-\(f.rawValue).bin"))
            // simgelerin hepsi açık
            let own = f.native()
            for k in KrIcons.kinds { KrIcons.set(f, k.key, true) }
            let x = f.make()
            KrIcons.reset(f)
            lines.append("KR|\(f.name)|hepsi|kendinde=\(own.sorted().joined(separator: ","))|bayt=\(x.file.count)|sorun=\(KrDial.problem(x.file, f.model) ?? "yok")")
            if let png = UIImage(cgImage: x.preview.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-kr-\(f.rawValue)-hepsi.png")) }
        }
    }
}
