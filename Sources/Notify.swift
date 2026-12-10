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

    /// Kapalı uygulamaların bitleri 0, geri kalan her şey (bilinmeyen bitler dahil) KIE OS'taki gibi açık
    static func mask(off: Set<Int>) -> [UInt8] {
        var m: [UInt8] = [0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0xff, 0xff]
        for i in off {
            let bit = i + 1
            m[bit / 8] &= ~UInt8(1 << (bit % 8))
        }
        return m
    }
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
        .preferredColorScheme(.dark)
    }
}
