import SwiftUI

/// Saatin tanımadığı uygulamaların (hoparlör simgeli) bildirimini yalnız saatte keser; telefonda hiçbir şey değişmez.
/// Saatin 0x05 izin maskesi kullanılır. 10.12.2026'da KIE OS kuruluyken SMS için işlememişti; KIE OS silindikten sonra yeniden deneniyor.
/// Design: Ali Kıyak
/// Saatte Titreşim AÇIKKEN, hangi işaretle gelen bildirimin titreşimsiz geldiğini bulur
struct QuietNoticeRow: View {
    @ObservedObject var m: Model
    @State private var msg = ""
    // 2. tur: F (5. bayt 1) görünmemişti; 5. baytın diğer bitleri ve 3.-4. baytın 2/4 değerleri
    static let heads: [[UInt8]] = [[0,0,0,0,2], [0,0,0,0,4], [0,0,0,0,8], [0,0,0,0,0x10], [0,0,0,0,0x20], [0,0,0,0,0x40], [0,0,0,0,0x80], [0,0,2,0,0], [0,0,4,0,0], [0,0,0,2,0], [0,0,0,4,0], [0,0,0,0,0]]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("Sessiz bildirim denemesini başlat") {
                guard let id = m.deviceId else { msg = "Önce saati seç."; return }
                m.busy = true; msg = "Gönderiliyor, yaklaşık 1,5 dakika. Saati bileğinde tut…"
                m.up.noticeHeads = Self.heads
                m.up.upload(id: id, file: nil, faceId: 0, notice: ("", ""), noticeApp: 1) { ok, t in
                    m.up.noticeHeads = nil; m.busy = false
                    let r = m.up.noticeRefused.map { String(UnicodeScalar(UInt8(65 + Int($0)))) }.joined(separator: ", ")
                    msg = ok ? "Bitti. Hangileri titremeden geldi? (A, B, C…)" + (r.isEmpty ? "" : " Saat kabul etmedi: " + r) : t
                    Model.keepLog("Sessiz bildirim denemesi: " + msg)
                }
            }.buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Önce saatte Ses ve Titreşim › Titreşim'i AÇ. Saate 6 saniye arayla \"Deneme A\"… \"Deneme L\" diye 12 mesaj gelir. Her birinde saat titredi mi, not al.").font(.footnote).foregroundColor(.gray)
        }
    }
}

struct SpeakerMuteRow: View {
    @ObservedObject var m: Model
    @AppStorage("spkState") private var state = 0   // 0 açık, 1 hoparlör kesik, 2 hepsi kesik (deneme)
    @State private var finder = false
    static let others = NotifyApps.list.count - 1

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("1. Hoparlörlüleri saatte kes") {
                NotifyApps.off = [Self.others]; state = 1
                m.enableNotifications(mask: NotifyApps.mask(off: [Self.others]))
            }.buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            Button("2. Olmadıysa: hepsini geçici kes") {
                state = 2
                // bit 0 aramalar, bit 1 SMS (bizim mesaj balonu) açık kalır
                m.enableNotifications(mask: NotifyApps.clear(Array(2..<64)))
            }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
            Button("3. Hoparlörün yerini bul") { NotifyApps.off = [Self.others]; state = 1; finder = true }
                .buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
            Button("Eski hâline döndür") { NotifyApps.off = []; state = 0; m.enableNotifications() }
                .buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
            if state == 2 { Text("Saatte bildirimler şu an kesik. Deneme bitince \"Eski hâline döndür\"e bas.").font(.footnote.bold()).foregroundColor(.orange) }
            if state == 1 { Text("Hoparlörlü bildirimleri kesme ayarı saate gönderildi. Kestirmeye eklemediğin uygulamalar saate gelmeyebilir.").font(.footnote).foregroundColor(.orange) }
            if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
            Text("Yalnız saati etkiler, telefondaki bildirimler aynen kalır.").font(.footnote).foregroundColor(.gray)
        }
        .sheet(isPresented: $finder) {
            NavigationView {
                BitFinderView(m: m, app: Self.others)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { finder = false } } }
            }.preferredColorScheme(.dark)
        }
    }
}
