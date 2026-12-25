import SwiftUI

/// Araçlar › Kr saat: yuvarlak Kieslect Kr için kadran seçme ve gönderme. Design: Ali Kıyak
struct KrView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var link = KrLink.shared
    @AppStorage(KrWeather.autoKey) private var autoWx = true
    @State private var pics: [Int: UIImage] = [:]
    @State private var face = KrFace(rawValue: UserDefaults.standard.integer(forKey: "krFace")) ?? .orange
    @State private var showLog = false
    private let accent = Color(red: 0.42, green: 0.30, blue: 0.96)

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    title("Saat")
                    if link.found.isEmpty {
                        HStack(spacing: 10) { ProgressView(); Text("Kr aranıyor. Ekranını açıp telefona yaklaştır.").font(.subheadline).foregroundColor(.gray) }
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
                    HStack(alignment: .top, spacing: 14) { ForEach(KrFace.allCases) { f in card(f) } }

                    Button { link.send(face) } label: {
                        Text(link.busy ? "Gönderiliyor…" : "Kr'ye gönder").font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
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
                        Text(lastWx).font(.footnote).foregroundColor(.gray)
                    }
                    .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13)))

                    Text("Gönderirken bu sayfayı kapatma. Kr dışarıdan tek kadran tutar, yeni gönderdiğin eskisinin yerine geçer. Semt adı ve gökyüzü gönderdiğin andaki halidir. KS Pro bundan etkilenmez.")
                        .font(.footnote).foregroundColor(.gray)
                    if !link.log.isEmpty {
                        DisclosureGroup("Kayıt", isExpanded: $showLog) {
                            Text(link.log.joined(separator: "\n")).font(.system(size: 12, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled).padding(.top, 6)
                        }
                        .font(.subheadline)
                    }
                    Text("Design: Ali Kıyak").font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity)
                }
                .padding(18)
            }
            .navigationTitle("Kr saat").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() }.disabled(link.busy) } }
        }
        .navigationViewStyle(.stack)
        .interactiveDismissDisabled(link.busy)
        .onAppear {
            link.start()
            DispatchQueue.global(qos: .userInitiated).async {
                for f in KrFace.allCases {
                    let im = UIImage(cgImage: f.make().preview.cgImage)
                    DispatchQueue.main.async { pics[f.rawValue] = im }
                }
            }
        }
        .onDisappear { link.stop() }
        .onChange(of: link.busy) { b in UIApplication.shared.isIdleTimerDisabled = b }   // gönderirken ekran kapanmasın
    }

    private var lastWx: String {
        let d = UserDefaults.standard
        guard let at = d.object(forKey: "krWxAt") as? Date else { return "Hava henüz gönderilmedi. İlk gönderimden sonra uygulama havayı yeniledikçe Kr'ye de gönderir." }
        return "Son gönderim: \(DateFormatter.localizedString(from: at, dateStyle: .short, timeStyle: .short)), \(d.string(forKey: "krWxText") ?? "")"
    }

    private func title(_ t: String) -> some View { Text(t).font(.system(size: 15, weight: .semibold)).foregroundColor(.gray) }

    private func card(_ f: KrFace) -> some View {
        Button { face = f; UserDefaults.standard.set(f.rawValue, forKey: "krFace") } label: {
            VStack(spacing: 7) {
                ZStack {
                    Circle().fill(Color.black)
                    if let im = pics[f.rawValue] { Image(uiImage: im).resizable().scaledToFit().clipShape(Circle()) } else { ProgressView().tint(.white) }
                }
                .aspectRatio(1, contentMode: .fit).padding(5)
                .overlay(Circle().stroke(face == f ? accent : Color.gray.opacity(0.3), lineWidth: face == f ? 4 : 1.5))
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
        for f in KrFace.allCases {
            let m = f.make()
            lines.append("KR|\(f.name)|bayt=\(m.file.count)|sorun=\(KrDial.problem(m.file) ?? "yok")")
            if let png = UIImage(cgImage: m.preview.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-kr-\(f.rawValue).png")) }
            try? m.file.write(to: dir.appendingPathComponent("zz-kr-\(f.rawValue).bin"))
        }
    }
}
