import SwiftUI

/// KIE OS'taki "Bildirim" sayfasının karşılığı: uygulama uygulama bildirim aç/kapat.
/// Saate 0x05 komutuyla 8 baytlık bir maske gider. Sıra KIE OS listesindeki sıradır.
/// Bit 0 aramalar için ayrılmış kabul edildi (hep açık), listedeki i. uygulama bit i+1.
enum NotifyApps {
    struct App: Identifiable { let id: Int; let name: String; let icon: String; let color: Color }
    static let list: [App] = {
        let raw: [(String, String, Color)] = [
            ("SMS", "message.fill", .green),
            ("e-posta", "envelope.fill", .orange),
            ("Takvim", "calendar", .teal),
            ("WhatsApp", "phone.bubble.left.fill", Color(red: 0.15, green: 0.8, blue: 0.4)),
            ("Facebook", "f.circle.fill", .blue),
            ("Twitter (X)", "xmark", Color(white: 0.85)),
            ("YouTube", "play.rectangle.fill", .red),
            ("Instagram", "camera.fill", .pink),
            ("Skype", "s.circle.fill", .cyan),
            ("LinkedIn", "briefcase.fill", .blue),
            ("Line", "bubble.left.fill", .green),
            ("Snapchat", "camera.viewfinder", .yellow),
            ("Telegram", "paperplane.fill", .cyan),
            ("KakaoTalk", "bubble.left.fill", .yellow),
            ("WeChat", "bubble.left.and.bubble.right.fill", .green),
            ("QQ", "q.circle.fill", Color(white: 0.85)),
            ("TikTok", "music.note", .pink),
            ("Gmail", "envelope.open.fill", .red),
            ("Messenger", "bolt.horizontal.circle.fill", .purple),
            ("Pinterest", "p.circle.fill", .red),
            ("HangOut", "hexagon.fill", .orange),
            ("Outlook", "tray.fill", .blue),
            ("Truecaller", "phone.fill", .blue),
            ("Tumblr", "t.circle.fill", .indigo),
            ("Flickr", "circle.grid.2x1.fill", .pink),
            ("VK", "v.circle.fill", .blue),
            ("Viber", "phone.circle.fill", .purple),
            ("Hangouts", "quote.bubble.fill", .green),
            ("Diğerleri", "speaker.wave.2.fill", .yellow),
        ]
        return raw.enumerated().map { App(id: $0.offset, name: $0.element.0, icon: $0.element.1, color: $0.element.2) }
    }()

    static let key = "notifyOff"
    static var off: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: key) as? [Int] ?? []) }
        set { UserDefaults.standard.set(Array(newValue).sorted(), forKey: key) }
    }

    /// "Bit bul" ile bulunan gerçek bitler (uygulama sırası -> bit). Bulunmayanlar tahmin: sıra + 1
    static let bitsKey = "notifyBits"
    static var found: [Int: Int] {
        get {
            let d = UserDefaults.standard.dictionary(forKey: bitsKey) as? [String: Int] ?? [:]
            var r: [Int: Int] = [:]; for (k, v) in d { if let i = Int(k) { r[i] = v } }; return r
        }
        set { UserDefaults.standard.set(Dictionary(uniqueKeysWithValues: newValue.map { ("\($0.key)", $0.value) }), forKey: bitsKey) }
    }
    static func bit(_ i: Int) -> Int { found[i] ?? (i + 1) }

    static func clear(_ bits: [Int]) -> [UInt8] {
        var m: [UInt8] = [0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff]
        // 6. bayt kadran seçer (bkz. BuiltinFaces): bildirim için kullanılmaz
        for b in bits where b >= 0 && b < 64 && b / 8 != 5 { m[b / 8] &= ~UInt8(1 << (b % 8)) }
        return m
    }
    /// Kapalı uygulamaların bitleri 0, geri kalan her şey (bilinmeyen bitler dahil) KIE OS'taki gibi açık
    static func mask(off: Set<Int>) -> [UInt8] { clear(off.map { bit($0) }) }
}

struct NotifyView: View {
    @ObservedObject var m: Model
    @State var off: Set<Int> = NotifyApps.off
    @Environment(\.dismiss) var dismiss
    let acc = Color(red: 1, green: 0.45, blue: 0.2)

    func row(_ a: NotifyApps.App) -> some View {
        HStack(spacing: 14) {
            Image(systemName: a.icon).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(Circle().fill(a.color.opacity(0.9)))
            Text(a.name).font(.system(size: 17))
            if NotifyApps.found[a.id] != nil || a.id == 0 { Image(systemName: "checkmark.seal.fill").font(.caption).foregroundColor(.green) }
            Spacer()
            Toggle("", isOn: Binding(get: { !off.contains(a.id) }, set: { on in
                if on { off.remove(a.id) } else { off.insert(a.id) }
                NotifyApps.off = off
            })).labelsHidden().tint(acc)
        }.padding(.vertical, 4)
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    Text("Kapattığın uygulamaların bildirimleri saate gelmez. Değişikliklerden sonra \"Saate gönder\"e bas. Aramalar her zaman gelir.")
                        .font(.footnote).foregroundColor(.gray)
                }
                Section("Sistem") { ForEach(NotifyApps.list.prefix(3)) { row($0) } }
                Section("Uygulama bildirimi") { ForEach(NotifyApps.list.dropFirst(3).dropLast()) { row($0) } }
                Section { row(NotifyApps.list.last!) }
                Section {
                    NavigationLink("Çalışmayan uygulamayı bul (bit bulucu)") { BitFinderView(m: m) }
                } footer: {
                    Text("Bir uygulamayı kapattığın hâlde bildirimi geliyorsa buradan bul. Birkaç deneme mesajıyla saatin o uygulama için kullandığı yer bulunur; yeşil rozet bulunmuş demek.")
                }
                Section {
                    HStack {
                        Button("Hepsini aç") { off = []; NotifyApps.off = off }
                        Spacer()
                        Button("Hepsini kapat") { off = Set(NotifyApps.list.map { $0.id }); NotifyApps.off = off }
                    }.font(.subheadline)
                }
                Section {
                    Button {
                        m.enableNotifications(mask: NotifyApps.mask(off: off))
                    } label: {
                        Text(m.busy ? "Gönderiliyor…" : "Saate gönder").bold().frame(maxWidth: .infinity)
                    }.disabled(m.busy)
                    if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
                } footer: {
                    Text("Deneme: önce sadece WhatsApp'ı kapatıp gönder, sonra kendine WhatsApp mesajı attır. iPhone'da Ayarlar › Bluetooth › Ks Pro › \"Sistem Bildirimlerini Paylaş\" açık olmalı.")
                }
            }
            .navigationTitle("Bildirimler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}


/// Bir uygulamanın saatteki bitini ikiye bölerek bulur: her adımda adayların yarısı kapatılır,
/// kullanıcı mesajın gelip gelmediğini söyler. 64 adaydan en çok 6 adımda bulunur.
struct BitFinderView: View {
    @ObservedObject var m: Model
    @State var app = 3
    @State var cand: [Int] = []
    @State var sent = false
    @State var done: Int? = nil
    let acc = Color(red: 1, green: 0.45, blue: 0.2)

    func start() {
        // SMS (bit 1) denendi ve çalıştı; bulunan diğer uygulamaların bitleri de aday değil
        var known = Set(NotifyApps.found.filter { $0.key != app }.map { $0.value }); known.insert(1)
        cand = (0..<64).filter { !known.contains($0) }
        sent = false; done = nil
    }
    var half: [Int] { Array(cand.prefix(cand.count / 2)) }
    func send() { m.enableNotifications(mask: NotifyApps.clear(half)); sent = true }
    func answer(came: Bool) {
        cand = came ? Array(cand.dropFirst(cand.count / 2)) : half
        sent = false
        if cand.count == 1 {
            done = cand[0]
            var f = NotifyApps.found; f[app] = cand[0]; NotifyApps.found = f
            m.enableNotifications(mask: NotifyApps.mask(off: NotifyApps.off))
        }
    }
    var name: String { NotifyApps.list[app].name }
    var speaker: Bool { app == NotifyApps.list.count - 1 }
    var stepTitle: String { "Kalan aday: \(cand.count)" }

    var body: some View {
        List {
            Section {
                Picker("Uygulama", selection: $app) {
                    ForEach(NotifyApps.list.dropFirst()) { Text($0.name).tag($0.id) }
                }.onChange(of: app) { _ in start() }
            } footer: { Text(speaker ? "Her adımda hoparlörle gelen bir bildirim gerekir, örneğin kameranın önünden geç." : "KIE OS kapalı olmalı. Her adımda \(name) mesajı attırman gerekecek.") }
            if let b = done {
                Section {
                    Label("\(name) bulundu (yer \(b)). \(speaker ? "Hoparlörlüler artık saate gelmemeli." : "Artık Bildirimler sayfasında kapatınca gelmemeli.")", systemImage: "checkmark.seal.fill").foregroundColor(.green)
                    Button("Başka uygulama bul") { start() }
                }
            } else if cand.isEmpty {
                Section { Text("Bulunamadı. Baştan dene; her cevaptan önce mesajın gerçekten gelmesi için yarım dakika bekle.").foregroundColor(.orange); Button("Baştan başla") { start() } }
            } else {
                Section(stepTitle) {
                    if !sent {
                        Button { send() } label: { Text(m.busy ? "Gönderiliyor…" : "Deneme ayarını saate gönder").bold().frame(maxWidth: .infinity) }.disabled(m.busy)
                        Text("Bu adımda başka bazı uygulamalar da geçici olarak kapanabilir; sonunda ayarların geri yüklenir.").font(.footnote).foregroundColor(.gray)
                    } else {
                        Text(speaker ? "Şimdi kameranın önünden geç, 20 saniye bekle. Saate HOPARLÖR simgeli bildirim geldi mi?" : "Şimdi kendine bir \(name) mesajı attır. Saate geldi mi?").font(.subheadline)
                        HStack {
                            Button("Geldi") { answer(came: true) }.buttonStyle(.borderedProminent).tint(.green)
                            Spacer()
                            Button("Gelmedi") { answer(came: false) }.buttonStyle(.borderedProminent).tint(.red)
                        }.disabled(m.busy)
                    }
                    if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
                }
                Section { Button("Baştan başla", role: .destructive) { start() } }
            }
        }
        .navigationTitle("Bit bulucu")
        .onAppear { if cand.isEmpty && done == nil { start() } }
    }
}
