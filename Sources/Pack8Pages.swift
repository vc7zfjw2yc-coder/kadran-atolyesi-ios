import SwiftUI
import UIKit

private var tone: Color { ContentView.violet }

struct PhoneLeftPage: View {
    @State private var on = PhoneLeft.on
    @State private var level = PhoneLeft.level
    @State private var notHome = PhoneLeft.notHome
    @State private var find = PhoneLeft.find
    @State private var red = PhoneLeft.red
    @State private var sig: Int?
    @State private var sent = false
    private let sample: Int?
    private let beat = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    init(sample: Int? = nil) { self.sample = sample }
    var body: some View {
        Form {
            Section {
                Toggle("Telefon uzaklaşınca saat titresin", isOn: Binding(get: { on }, set: { on = $0; PhoneLeft.on = $0 })).tint(tone)
                if on {
                    Picker("Nasıl uyarsın", selection: Binding(get: { find }, set: { find = $0; PhoneLeft.find = $0 })) { Text("Saati bul ekranı").tag(true); Text("Bildirim").tag(false) }
                    Picker("Ne zaman uyarsın", selection: Binding(get: { level }, set: { level = $0; PhoneLeft.level = $0 })) { Text("Erken").tag(0); Text("Normal").tag(1); Text("Geç").tag(2) }
                    Toggle("Evdeyken uyarmasın", isOn: Binding(get: { notHome }, set: { notHome = $0; PhoneLeft.notHome = $0 })).tint(tone)
                }
            } footer: { Text(foot) }
            if on, !KeepAwake.on, sample == nil {
                Section { Text("Uygulama arka planda durursa uyarı gelmez. Hava ve güncelleme ayarlarından \"arka planda canlı tut\"u aç.").foregroundColor(.orange) }
            }
            Section {
                HStack { Text("Telefonun sinyali"); Spacer(); Text(sig.map(PhoneLeft.word) ?? "Saat bağlı değil").foregroundColor(.gray) }
                if let d = PhoneLeft.last { HStack { Text("Son uyarı"); Spacer(); Text(DayBell.text(d, "d MMM HH:mm")).foregroundColor(.gray) } }
                Button(sent ? "Saate gönderildi" : "Deneme uyarısı gönder") { PhoneLeft.ring(nil); sent = true; DispatchQueue.main.asyncAfter(deadline: .now() + 4) { sent = false } }.tint(tone).disabled(sent)
            } footer: { Text("Denemek için telefonu masaya bırak, saatle uzaklaş.") }
            Section {
                Toggle("Kopunca simge kırmızı olsun", isOn: Binding(get: { red }, set: { red = $0; PhoneLeft.red = $0 })).tint(tone)
            } footer: { Text("Kadrandaki bağlantı simgesi, telefon uzaktayken gri yerine kırmızı olur. Bir kez yüklenir, sonra yüklemesiz çalışır.") }
        }
        .onAppear { read() }
        .onReceive(beat) { _ in read() }
    }
    private var foot: String {
        guard on else { return "Bağlantı kopmadan hemen önce haber verir." }
        if notHome { return HomeWay.home == nil ? "Önce Eve varış sayfasında ev yerini seç." : "Dikkat: telefonu evde unutursan da uyarmaz." }
        return "Telefon cebindeyken uyarmaz. Çok sık uyarırsa \"Geç\"i seç."
    }
    private func read() { if let s = sample { sig = s } else { Model.shared.up.rssi { sig = $0.flatMap { $0 < 0 ? $0 : nil } } } }
}

struct PartnerPage: View {
    @State private var name = PartnerNote.name
    @State private var bell = PartnerNote.bell
    @State private var last = PartnerNote.last
    @State private var help = false
    @Environment(\.openURL) private var openURL
    init(help: Bool = false) { _help = State(initialValue: help) }
    private let steps = ["Kestirmeler'de Otomasyon'a, sonra + düğmesine bas, Mesaj'ı seç.",
                         "Gönderen olarak eşini seç. Mesaj içeriğine not yaz.",
                         "Hemen Çalıştır'ı seç, Sonraki'ye bas.",
                         "Yeni boş otomasyon: arama yerine Eşimden not yaz, eylemi ekle.",
                         "Mesaj yazan yere basılı tut, Kestirme Girişi'ni seç, Bitti'ye bas."]
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) { Text("Eşin SMS ile şöyle yazar:").font(.subheadline).foregroundColor(.gray); Text("not ekmek al").font(.title3.weight(.semibold)) }.padding(.vertical, 2)
            } footer: { Text("\"ekmek al\" saatine gelir ve Hızlı not kadranında durur. WhatsApp mesajları okunamaz, SMS olmalı.") }
            Section {
                HStack { Text("Saatte yazacak ad"); TextField("Eşim", text: $name).multilineTextAlignment(.trailing).onChange(of: name) { PartnerNote.name = $0 } }
                Toggle("Saat titresin", isOn: Binding(get: { bell }, set: { bell = $0; PartnerNote.bell = $0 })).tint(tone)
            }
            Section("Son gelen") {
                Text(last.isEmpty ? "Henüz gelmedi" : last).foregroundColor(last.isEmpty ? .gray : .primary)
                Button("Deneme notu yaz") { if let t = PartnerNote.take("not Deneme notu") { PartnerNote.ring(t) { _ in } }; last = PartnerNote.last }.tint(tone)
            }
            Section {
                DisclosureGroup("Nasıl kurulur (bir kez)", isExpanded: $help) {
                    ForEach(steps.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(tone).frame(width: 18); Text(steps[i]) }
                    }
                }.tint(tone)
                Button("Kestirmeler'i aç") { if let u = URL(string: "shortcuts://") { openURL(u) } }.tint(tone)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in last = PartnerNote.last }
    }
}

/// Denetim görüntüleri: ayar-p8<sayfa>
struct Pack8Shot: View {
    let name: String
    init(name: String) {
        self.name = name
        let ud = UserDefaults.standard
        ud.set(name == "ayar-p8tel", forKey: "telUnut"); ud.set(Date().addingTimeInterval(-7200), forKey: "telUnutSon"); ud.set("31 Ara 17:40 · ekmek ve süt al", forKey: "esSon")
        ud.set(try? JSONEncoder().encode([QuickNotes.Note(text: "ekmek ve süt al", from: "Eşim"), QuickNotes.Note(text: "Ustayı ara")]), forKey: "hizliNot")
    }
    var body: some View {
        switch name {
        case "ayar-p8tel", "ayar-p8telkapali": PhoneLeftPage(sample: -64)
        case "ayar-p8not": QuickNotesPage()
        case "ayar-p8kur": PartnerPage(help: true)
        default: PartnerPage()
        }
    }
}

extension FaceCheck {
    static func pack8(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        for t in ["not ekmek al", "Not: süt", "NOT\nyarın geç kal", "notlar nerede", "not'u gördün mü", "not", "Notu aldım", "akşama not al", "not - 2 ekmek"] { lines.append("NOT|\(t.replacingOccurrences(of: "\n", with: "/"))|\(PartnerNote.text(t) ?? "-")") }
        func run(_ n: String, _ a: [Int], _ limit: Int = -88) {
            var r = PhoneLeft.Rule(), o: [Int] = []
            for (i, v) in a.enumerated() where r.feed(v, limit: limit) { o.append(i); r.done() }
            lines.append("UZAK|\(n)|\(o)")
        }
        run("uzaklasma", [-60, -72, -84, -90, -94, -97]); run("tek dusus", [-60, -92, -70, -91, -66]); run("dalgali", [-89, -90, -86, -91, -92, -84, -90, -93]); run("donus", [-90, -91, -70, -68, -66, -89, -92])
        lines.append("KIPIR|durgun \(PhoneLeft.moving((0..<24).map { 1 + 0.004 * sin(Double($0)) }))|yuruyus \(PhoneLeft.moving((0..<24).map { 1 + 0.2 * sin(Double($0)) }))")
        QuickNotes.list = []; PartnerNote.take("not eczaneden ilacımı al, dönüşte de anneme uğrayıp anahtarı bırak"); PartnerNote.take("not eczaneden ilacımı al, dönüşte de anneme uğrayıp anahtarı bırak")
        lines.append("NOTSAY|\(QuickNotes.list.count)")
        one(PackFace.note, "es", nil, Look1())
        // kırmızı kopuk simge
        let old = PhoneLeft.red
        for on in [false, true] {
            UserDefaults.standard.set(on, forKey: "kopukKirmizi")
            let b = Bitmap(420, 120); b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: 420, height: 120))
            for s in 0..<5 { Renderer.linkStyle = s; Renderer.linkScale = 1.5; let l = Renderer.linkIcons(20); b.draw(l[0], 20 + s * 80, 14); b.draw(l[1], 20 + s * 80, 70) }
            if let c = b.ctx.makeImage(), let d = UIImage(cgImage: c).pngData() { try? d.write(to: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("facecheck/zz-yeni-000-simge\(on ? "kirmizi" : "gri").png")) }
        }
        Renderer.linkStyle = 0; UserDefaults.standard.set(old, forKey: "kopukKirmizi"); QuickNotes.list = []
    }
}
