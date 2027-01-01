import SwiftUI
import PhotosUI

/// Ayar satırı: simge, ad ve altında neyin seçili olduğu
struct SetRow: View {
    let icon: String, color: Color, title: String, note: String
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                .frame(width: 32, height: 32).background(RoundedRectangle(cornerRadius: 8.5).fill(color))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.gray).lineLimit(1) }
            }
        }.padding(.vertical, 3)
    }
}
private let red2 = Color(red: 0.92, green: 0.3, blue: 0.3)

// MARK: - Hava ve otomatik güncelleme

/// Ana sayfada yalnız ana anahtar ve bölümler; ayrıntılar kendi sayfasında. Yönetici: Ali Kıyak
struct WeatherSettings: View {
    @ObservedObject var m: Model
    let acc: Color
    var only: Page? = nil
    @AppStorage("cityMode") private var cityMode = 0
    @AppStorage("cityWhen") private var cityWhen = 0
    @AppStorage("placesOnCharge") private var onCharge = true
    @AppStorage("placesAtNight") private var atNight = true
    @AppStorage("widgetOnOpen") private var widgetOnOpen = false
    @AppStorage("mapSpan") private var mapSpan = 900
    @State private var route = false

    enum Page: String, CaseIterable { case yer, arka, kadran, harita, gecmis, kayit }

    private var ud: UserDefaults { .standard }
    private func clock(_ k: String) -> String { (ud.object(forKey: k) as? Date).map { $0.formatted(date: .omitted, time: .shortened) } ?? "—" }

    func title(_ p: Page) -> String {
        switch p {
        case .yer: return "Konum ve semt"
        case .arka: return "Arka planda güncelleme"
        case .kadran: return "Kadranda hava"
        case .harita: return "Harita ve konum geçmişi"
        case .gecmis: return "Hava geçmişi"
        case .kayit: return "Kayıtlar"
        }
    }
    private func link(_ p: Page, _ icon: String, _ c: Color, _ note: String) -> some View {
        NavigationLink { page(p) } label: { SetRow(icon: icon, color: c, title: title(p), note: note) }
    }

    var body: some View {
        if let p = only { page(p) } else {
            Form {
                Section {
                    Toggle("Otomatik güncelle", isOn: $m.auto).tint(acc)
                    Button("Şimdi güncelle") { m.sendWeather() }.disabled(m.busy)
                } footer: { Text("Saat ve hava yarım saatte bir yenilenir. Son güncelleme: \(clock("lastSync"))") }
                Section {
                    link(.yer, "location.fill", .blue, ["İlçe", "Semt", "İlçe, semt"][min(2, max(0, cityMode))] + (m.followCity ? " · yer değişince yenilenir" : ""))
                    link(.arka, "arrow.triangle.2.circlepath", Color(red: 0.2, green: 0.74, blue: 0.36), !KeepAwake.on ? "Kapalı" : KeepAwake.diagOK() ? "Açık" : "Açık ama izin eksik")
                    link(.kadran, "cloud.sun.fill", Color(red: 1, green: 0.62, blue: 0.04), SkyAuto.enabled ? "Gökyüzü kendiliğinden değişir" : "Gökyüzü sabit")
                    link(.harita, "map.fill", Color(red: 0.35, green: 0.34, blue: 0.84), m.followMap ? "Harita beni takip ediyor" : "Takip kapalı")
                    NavigationLink { AppleWxPage() } label: { SetRow(icon: "thermometer.medium", color: .blue, title: "Apple derecesi", note: AppleWxPage.note) }
                }
                Section { link(.gecmis, "calendar", Color(red: 0.96, green: 0.36, blue: 0.3), "Ay ay, gün gün ne olmuş") }
                Section { link(.kayit, "list.bullet", Color(white: 0.5), "Sorun olursa buraya bak") }
            }
        }
    }

    @ViewBuilder func page(_ p: Page) -> some View {
        Group {
            switch p {
            case .yer: placePage
            case .arka: backPage
            case .kadran: facePage
            case .harita: mapPage
            case .gecmis: WxHistoryPage()
            case .kayit: logPage
            }
        }
        .navigationTitle(title(p)).navigationBarTitleDisplayMode(.inline)
    }

    private var placePage: some View {
        Form {
            Section {
                Picker("", selection: Binding(get: { cityMode }, set: { cityMode = $0; m.send() })) {
                    Text("İlçe").tag(0); Text("Semt").tag(1); Text("İlçe, semt").tag(2)
                }.pickerStyle(.segmented)
            } header: { Text("Kadranda yazan yer") } footer: { Text("Örnek: " + ["Mamak", "Kayaş", "Mamak, Kayaş"][min(2, max(0, cityMode))]) }
            Section {
                Toggle("Yer değişince güncelle", isOn: $m.followCity).tint(acc)
                if m.followCity {
                    Picker("Ne zaman", selection: Binding(get: { cityWhen }, set: { cityWhen = $0; ud.set("", forKey: "pendCity") })) {
                        Text("Hemen").tag(0); Text("Durunca").tag(1)
                    }.pickerStyle(.segmented)
                }
            } footer: {
                Text(!m.followCity ? "Kapalıyken yer yalnız normal güncellemede yenilenir."
                     : cityWhen == 1 ? "Araç durunca ya da aynı semtte 3 dakika kalınca güncellenir. Pil daha az gider. Konum izni \"Her Zaman\" olmalı."
                     : "Her yeni semtte güncellenir. Konum izni \"Her Zaman\" olmalı.")
            }
            Section {
                Toggle("Telefon şarjdayken", isOn: $onCharge).tint(acc)
                Toggle("Gece 02:00–06:00", isOn: $atNight).tint(acc)
            } header: { Text("Yeni semtleri kadrana ekle") } footer: { Text("Yeni semt öğrenildiyse saatte bir kez yükleme ekranı çıkar. İkisi de kapalıysa yalnız \"Saate gönder\"e basınca eklenir.") }
            Section { } footer: { Text("Semt adı iPhone haritasından, orada yoksa OpenStreetMap'ten gelir. © OpenStreetMap katkıcıları") }
        }
    }

    private var backPage: some View {
        Form {
            Section {
                Toggle("Arka planda canlı tut", isOn: Binding(get: { KeepAwake.on }, set: { KeepAwake.shared.set($0); m.objectWillChange.send() })).tint(acc)
            } footer: { Text("Uygulama kapalıyken de saate hava gönderir. Uygulamayı yukarı kaydırıp kapatma. Pil biraz daha fazla harcanır.") }
            Section {
                Text(KeepAwake.diag().replacingOccurrences(of: " · ", with: "\n")).font(.subheadline).foregroundColor(KeepAwake.diagOK() ? .uiInk : red2)
            } header: { Text("İzinler") } footer: { if !KeepAwake.diagOK() { Text("Konum izni \"Her Zaman\" ve düşük güç modu kapalı olmalı.") } }
            Section {
                Toggle("Uygulama açılınca widget'ı da yenile", isOn: $widgetOnOpen).tint(acc)
            } footer: { Text("Kapalıyken ana ekrandaki widget kendi zamanında, yaklaşık 30 dakikada bir yenilenir.") }
        }
    }

    private var facePage: some View {
        Form {
            Section {
                Toggle("Gökyüzü kendiliğinden değişsin", isOn: Binding(get: { SkyAuto.enabled }, set: { SkyAuto.enabled = $0; m.objectWillChange.send() })).tint(acc)
            } footer: { Text("Gökyüzü resimli kadranlarda hava değişince kadran bir kez yüklenir. Kapatırsan resim aynı kalır. Gökyüzü hava 4 yüklemeden değişir.") }
            Section {
                Toggle("\"Hava güncellendi\" yazısı", isOn: $m.d.showWxTime).tint(acc)
                if m.d.showWxTime {
                    HStack {
                        Text("Boyut")
                        Slider(value: Binding(get: { m.d.size("havasaat") }, set: { m.d.setSize("havasaat", $0) }), in: 0.6...2.0, step: 0.05).tint(acc)
                        Text("%\(Int(m.d.size("havasaat") * 100))").font(.footnote).foregroundColor(.gray)
                    }
                }
            }
        }
    }

    private var mapPage: some View {
        Form {
            Section {
                Toggle("Harita beni takip etsin", isOn: $m.followMap).tint(acc)
                Picker("Ölçek", selection: $mapSpan) {
                    Text("Mahalle").tag(400); Text("Semt").tag(900); Text("İlçe").tag(2500); Text("Şehir").tag(8000)
                }
            } footer: { Text("Harita kadranı seçiliyken 300–500 metrede bir yenilenir. Konum izni \"Her Zaman\" olmalı.") }
            Section { Button("Konum geçmişi") { route = true } }
        }
        .sheet(isPresented: $route) {
            if #available(iOS 17.0, *) { RouteView() } else { Text("Konum geçmişi iOS 17 ve üstünde açılır.").padding() }
        }
    }

    private var logPage: some View {
        Form {
            Section("Son işlemler") {
                let h = ud.stringArray(forKey: "keepHist") ?? []
                let a = OpLog.plainDay(h.reversed())
                if a.isEmpty { Text("Kayıt yok").foregroundColor(.gray) }
                ForEach(a) { PlainRow(p: $0) }
            }
            Section {
                ForEach(OpLog.months, id: \.self) { k in NavigationLink(WxHistory.title(k)) { OpMonthPage(ym: k) } }
            } header: { Text("Bütün işlemler, ay ay") } footer: { Text("Kayıtlar silinmez, uygulamayı silene kadar kalır.") }
            Section("Durum") {
                info("Arka plan kontrolü", clock("keepTick"))
                info("Konum", clock("keepLoc"))
                info("Saate son gönderim", clock("lastSync"))
                info("Uygulama başladı", ud.string(forKey: "keepLaunch") ?? "—")
                if let t = ud.string(forKey: "keepPrevTick") { info("Önceki son kontrol", t) }
                if let mv = ud.object(forKey: "lastMove") as? Date { info("Son yer değişikliği", { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMM HH:mm"; return f.string(from: mv) }()) }
                if let g = ud.string(forKey: "keepGap") { Text("Son duraklama: " + g).font(.footnote).foregroundColor(red2) }
                if let g = ud.string(forKey: "keepStuck") { Text("Son takılma: " + g).font(.footnote).foregroundColor(red2) }
            }
            Section {
                Toggle("Deneme: 2 dakikada bir gönder", isOn: Binding(get: { Model.testOn }, set: { on in
                    if on { ud.set(Date().addingTimeInterval(3600), forKey: "testUntil") } else { ud.removeObject(forKey: "testUntil") }
                    m.objectWillChange.send()
                })).tint(.orange)
            } footer: { Text("1 saat sonra kendiliğinden kapanır.") }
        }
    }
    private func info(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).foregroundColor(.gray).multilineTextAlignment(.trailing) }.font(.subheadline)
    }
}

// MARK: - Saat ayarları

struct WatchSettings: View {
    @ObservedObject var m: Model
    let acc: Color
    @Binding var bgRev: Int
    var testFile: () -> Void = {}
    var only: Page? = nil
    @AppStorage("appBg") private var appBg = 0
    @AppStorage("look") private var look = 2
    @AppStorage("eskiAyarlar") private var oldMenu = false
    @AppStorage("eskiGaleri") private var oldGallery = false
    @State private var pick: PhotosPickerItem?
    @State private var showBat = false
    @State private var goneRev = 0
    @State private var head = ""
    @State private var text = ""

    enum Page: String, CaseIterable { case aod, ekran, alarm, hazir, bildirim, profil, simge, arkaplan, yedek, bulucu, widget, gorunum, pildost }

    func title(_ p: Page) -> String {
        switch p {
        case .aod: return "Daima açık ekran saatleri"
        case .ekran: return "Ekran ve ölçümler"
        case .alarm: return "Saat alarmları"
        case .hazir: return "Saatin hazır kadranları"
        case .bildirim: return "Bildirim ve mesaj"
        case .profil: return "Profil"
        case .simge: return "Uygulama simgesi"
        case .arkaplan: return "Uygulama arka planı"
        case .widget: return "Widget ve modlar"
        case .yedek: return "Yedekle ve paylaş"
        case .bulucu: return "Deneme araçları"
        case .gorunum: return "Görünüm"
        case .pildost: return "Pil dostu"
        }
    }
    private func link(_ p: Page, _ icon: String, _ c: Color, _ note: String) -> some View {
        NavigationLink { page(p) } label: { SetRow(icon: icon, color: c, title: title(p), note: note) }
    }

    var body: some View {
        if let p = only { page(p) } else if oldMenu { oldForm } else { newForm }
    }

    /// Eski düzen: Görünüm sayfasındaki anahtarla geri gelir
    private var oldForm: some View {
            Form {
                Section {
                    NavigationLink { StatusPage(m: m) } label: {
                        SetRow(icon: "checkmark.seal.fill", color: Color(red: 0.49, green: 0.4, blue: 1), title: "Her şey yolunda mı", note: { let n = StatusCheck.all(m, notices: StatusCheck.known).filter { !$0.ok }.count; return n == 0 ? "Sorun yok" : "\(n) şeye bakman gerek" }())
                    }
                    .onAppear { let old = StatusCheck.known; StatusCheck.probe { if $0 != old { m.objectWillChange.send() } } }
                } header: { Text("Durum") }
                Section {
                    Button { showBat = true } label: {
                        HStack { SetRow(icon: "battery.100", color: Color(red: 0.2, green: 0.74, blue: 0.36), title: "Saat pili", note: m.battery.map { "%\($0) · grafik ve kalan süre" } ?? "Grafik ve kalan süre"); Spacer(minLength: 6); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray) }.contentShape(Rectangle())
                    }.buttonStyle(.plain).sheet(isPresented: $showBat) { BatteryView(m: m) }
                    Toggle("Kilit ekranında pil", isOn: Binding(get: { m.liveOn }, set: { m.setLive($0) })).tint(acc)
                } header: { Text("Pil") } footer: { Text("Kilit ekranındaki pil en fazla 8 saat görünür, uygulamayı açınca yeniden başlar.") }
                Section("Saat") {
                    Toggle("Daima açık ekran", isOn: Binding(get: { m.aod }, set: { m.setAOD($0) })).tint(acc).disabled(m.busy)
                    link(.aod, "clock.fill", Color(red: 0.35, green: 0.34, blue: 0.84), ChargeClock.summary)
                    link(.ekran, "sun.max.fill", Color(red: 1, green: 0.62, blue: 0.04), "Parlaklık, nabız, saati ayarla")
                    link(.alarm, "alarm.fill", Color(red: 0.2, green: 0.74, blue: 0.36), "Telefon uzaktayken de çalar")
                    link(.hazir, "square.grid.2x2.fill", Color(red: 0.6, green: 0.3, blue: 0.9), "Yükleme yapmadan geç")
                    link(.bildirim, "bell.fill", Color(red: 0.96, green: 0.26, blue: 0.35), "Bildirimleri aç, saate mesaj gönder")
                    link(.profil, "person.fill", Color(red: 0.1, green: 0.55, blue: 0.96), "Yaş, boy, kilo")
                }
                Section {
                    Picker("Uygulama rengi", selection: $look) { ForEach(Look.names.indices, id: \.self) { Text(Look.names[$0]).tag($0) } }
                    link(.simge, "app.fill", acc, AppIcons.summary)
                    link(.arkaplan, "paintbrush.fill", Color(red: 1, green: 0.62, blue: 0.04), AppBackground.names[min(max(0, appBg), AppBackground.names.count - 1)])
                    link(.gorunum, "paintpalette.fill", Color(red: 0.9, green: 0.3, blue: 0.5), "Düğme rengi, galeri ve Ayarlar düzeni")
                    link(.widget, "square.grid.2x2.fill", Color(red: 0.95, green: 0.45, blue: 0.2), "Dört kadran, Araba, İş, Uyku, vardiya")
                    link(.yedek, "square.and.arrow.up", Color(red: 0.2, green: 0.74, blue: 0.36), FullBackup.last.map { "Son tam yedek: " + FullBackup.day($0) } ?? "Tam yedek henüz alınmadı")
                } header: { Text("Uygulama") } footer: {
                    Text(AppExpiry.text() + "\nBitmeden 1 gün ve 2 saat önce hatırlatılır.")
                        .foregroundColor((AppExpiry.date?.timeIntervalSinceNow ?? 1e9) < 86400 ? .orange : .gray)
                }
            }
    }
    private var statusRow: some View {
                Section {
                    NavigationLink { StatusPage(m: m) } label: {
                        SetRow(icon: "checkmark.seal.fill", color: Color(red: 0.49, green: 0.4, blue: 1), title: "Her şey yolunda mı", note: { let n = StatusCheck.all(m, notices: StatusCheck.known).filter { !$0.ok }.count; return n == 0 ? "Sorun yok" : "\(n) şeye bakman gerek" }())
                    }
                    .onAppear { let old = StatusCheck.known; StatusCheck.probe { if $0 != old { m.objectWillChange.send() } } }
                } header: { Text("Durum") }
    }
    /// Düzenlenmiş menü (31.12.2026): satırlar toplandı, ayarların hepsi duruyor
    private var newForm: some View {
        Form {
            statusRow
            Section {
                    Button { showBat = true } label: {
                        HStack { SetRow(icon: "battery.100", color: Color(red: 0.2, green: 0.74, blue: 0.36), title: "Saat pili", note: m.battery.map { "%\($0) · grafik ve kalan süre" } ?? "Grafik ve kalan süre"); Spacer(minLength: 6); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray) }.contentShape(Rectangle())
                    }.buttonStyle(.plain).sheet(isPresented: $showBat) { BatteryView(m: m) }
                link(.pildost, "leaf.fill", Color(red: 0.16, green: 0.62, blue: 0.32), "Pili ne yiyor, nasıl azalır")
                Toggle("Kilit ekranında pil", isOn: Binding(get: { m.liveOn }, set: { m.setLive($0) })).tint(acc)
            } header: { Text("Pil") } footer: { Text("Kilit ekranındaki pil en fazla 8 saat görünür, uygulamayı açınca yeniden başlar.") }
            Section("Saat") {
                link(.ekran, "sun.max.fill", Color(red: 1, green: 0.62, blue: 0.04), "Parlaklık, nabız, saati ayarla")
                link(.alarm, "alarm.fill", Color(red: 0.2, green: 0.74, blue: 0.36), "Telefon uzaktayken de çalar")
                link(.hazir, "square.grid.2x2.fill", Color(red: 0.6, green: 0.3, blue: 0.9), "Yükleme yapmadan geç")
                link(.bildirim, "bell.fill", Color(red: 0.96, green: 0.26, blue: 0.35), "Bildirimleri aç, saate mesaj gönder")
                link(.profil, "person.fill", Color(red: 0.1, green: 0.55, blue: 0.96), "Yaş, boy, kilo")
            }
            Section {
                link(.gorunum, "paintbrush.fill", Color(red: 1, green: 0.62, blue: 0.04), "Düğme rengi, simge, arka plan")
                link(.widget, "square.grid.2x2.fill", Color(red: 0.95, green: 0.45, blue: 0.2), "Dört kadran, Araba, İş, Uyku, vardiya")
                link(.yedek, "square.and.arrow.up", Color(red: 0.2, green: 0.74, blue: 0.36), FullBackup.last.map { "Son tam yedek: " + FullBackup.day($0) } ?? "Tam yedek henüz alınmadı")
            } header: { Text("Uygulama") } footer: {
                Text(AppExpiry.text() + "\nBitmeden 1 gün ve 2 saat önce hatırlatılır.")
                    .foregroundColor((AppExpiry.date?.timeIntervalSinceNow ?? 1e9) < 86400 ? .orange : .gray)
            }
        }
    }
    /// Ekran ve ölçümler sayfasının en altında durur
    private var toolLink: AnyView { AnyView(link(.bulucu, "wrench.fill", Color(white: 0.5), "Normal kullanımda gerekmez")) }
    private var lookPage: AnyView {
        AnyView(Form {
            Section {
                Picker("Uygulama rengi", selection: $look) { ForEach(Look.names.indices, id: \.self) { Text(Look.names[$0]).tag($0) } }
                link(.simge, "app.fill", acc, AppIcons.summary)
                link(.arkaplan, "paintbrush.fill", Color(red: 1, green: 0.62, blue: 0.04), AppBackground.names[min(max(0, appBg), AppBackground.names.count - 1)])
            }
            TintRows()
            Section { Toggle("Tema galerisi eski düzeninde olsun", isOn: $oldGallery).tint(acc) } footer: { Text("Açarsan bölüm düğmeleri galerinin üstünde hep durur.") }
            if goneRev >= 0, !FaceHide.trashFaces.isEmpty {
                Section {
                    NavigationLink { TrashPage { goneRev += 1 } } label: {
                        HStack { Text("Silinen kadranlar"); Spacer(); Text("\(FaceHide.trashFaces.count)").foregroundColor(.secondary) }
                    }
                    Picker("Tamamen silinsin", selection: Binding(get: { FaceHide.days }, set: { FaceHide.days = $0; goneRev += 1 })) { ForEach(FaceHide.periods, id: \.days) { Text($0.name).tag($0.days) } }
                } footer: { Text(FaceHide.nextDays().map { "İçine gir, istediğini geri al. \($0 == 0 ? "Bugün" : "\($0) gün sonra") tamamen silinmeye başlar." } ?? "İçine gir, istediğini geri al.") }
            }
            Section { Toggle("Ayarlar eski düzeninde olsun", isOn: $oldMenu).tint(acc) } footer: { Text("Yeni düzeni beğenmezsen aç, Ayarlar eskisi gibi sıralanır.") }
        })
    }

    @ViewBuilder func page(_ p: Page) -> some View {
        Group {
            switch p {
            case .aod: Form { ChargeClockRows(acc: acc) }
            case .ekran: WatchPrefsPage(acc: acc, m: oldMenu ? nil : m, sync: oldMenu ? m : nil, tools: toolLink)
            case .gorunum: AnyView(lookPage)
            case .pildost: EasyBatteryPage(m: m, acc: acc)
            case .alarm: WatchAlarmPage(acc: acc)
            case .hazir: BuiltinFacesPage(acc: acc)
            case .bildirim: noticePage
            case .profil: Form { Section { ProfileView(m: m) } }
            case .simge: AppIconPage(acc: acc)
            case .arkaplan: backPage
            case .widget: ModesPage(m: m, acc: acc)
            case .yedek: Form { FullBackupRows(); Section { BackupView(m: m) } header: { Text("Yalnız seçili kadran") } }
            case .bulucu: probePage
            }
        }
        .navigationTitle(title(p)).navigationBarTitleDisplayMode(.inline)
    }

    private var noticePage: some View {
        Form {
            Section {
                Button("Saatte bütün bildirimleri aç") { NotifyApps.off = []; m.enableNotifications() }.disabled(m.busy)
            } footer: { Text("Tek tek uygulama seçmek için KIE OS'u kullan. iPhone'da Ayarlar › Bluetooth › Ks Pro › \"Sistem Bildirimlerini Paylaş\" açık olmalı.") }
            Section("Saate mesaj gönder") {
                TextField("Başlık", text: $head)
                TextField("Mesaj", text: $text)
                Button("Gönder") { m.sendNotice(head.isEmpty ? "Kadran Atölyesi" : head, text) }.disabled(m.busy || text.isEmpty)
                if !m.status.isEmpty, !m.status.hasPrefix("Göndermeden önce") { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
            }
            Section("Bildirimi başka simgeyle göster") { IconNoticeRow(m: m) }
        }
    }

    private var backPage: some View {
        Form {
            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 12) {
                    ForEach(0..<AppBackground.names.count, id: \.self) { i in
                        VStack(spacing: 6) {
                            AppBackground(index: i, rev: bgRev, thumb: true).frame(width: 64, height: 96).clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(appBg == i ? acc : Color.tone(0.25), lineWidth: appBg == i ? 3 : 1))
                            Text(AppBackground.names[i]).font(.caption2).foregroundColor(appBg == i ? Color.uiInk : .gray).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .onTapGesture { appBg = i }
                    }
                }.padding(.vertical, 6)
                PhotosPicker(selection: $pick, matching: .images) { Label("Kendi fotoğrafımı seç", systemImage: "photo") }
            } footer: { Text("Karanlık renkte görünür. Rengi Araçlar sayfasından değiştirebilirsin.") }
        }
        .onChange(of: pick) { it in
            Task {
                if let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d) {
                    let small = ui.preparingThumbnail(of: CGSize(width: 900, height: 900 * ui.size.height / max(1, ui.size.width))) ?? ui
                    try? small.jpegData(compressionQuality: 0.8)?.write(to: AppBackground.photoURL)
                    await MainActor.run { appBg = AppBackground.names.count - 1; bgRev += 1 }
                }
            }
        }
    }

    private var probePage: some View {
        Form {
            Section {
                Button(m.busy ? "Okunuyor…" : "Saatin ayarlarını oku") { m.probeSettings() }.disabled(m.busy)
                if !m.probe.isEmpty {
                    let changed: [(String, String)] = m.probe.filter { m.probePrev[$0.0] != nil && m.probePrev[$0.0] != $0.1 }.map { ($0.0, $0.1) }
                    if !m.probePrev.isEmpty {
                        Text(changed.isEmpty ? "Değişen yok" : "Değişen: " + changed.map { "\($0.0) \(m.probePrev[$0.0] ?? "") → \($0.1)" }.joined(separator: ", "))
                            .font(.footnote.monospaced()).foregroundColor(.orange)
                    }
                    Text(m.probe.map { "\($0.0)=\($0.1)" }.joined(separator: "  "))
                        .font(.caption2.monospaced()).foregroundColor(Color.tone(0.6)).textSelection(.enabled)
                }
            } header: { Text("Ayar bulucu") } footer: { Text("1) Oku. 2) Saatte tek bir ayarı değiştir. 3) Yine oku. Değişen satır turuncu olur, ekran görüntüsünü Claude'a gönder.") }
            Section { Button("Test dosyası gönder") { testFile() }.disabled(m.busy) }
        }
    }
}

/// Denetimde ekran görüntüsü: -sayfa hava, hava-yer, ayar, ayar-aod …
struct SettingsShot: View {
    let name: String
    @State private var rev = 0
    private let acc = ContentView.violet
    static func has(_ n: String) -> Bool { n.hasPrefix("hava") || n.hasPrefix("ayar") }
    var body: some View {
        let sub = name.contains("-") ? String(name.split(separator: "-")[1]) : ""
        NavigationView {
            Group {
                if name == "ayar-durum" { StatusPage(m: Model.shared) }
                else if name == "ayar-pbarac" { CarPanelPage() }
                else if name == "ayar-pbwidget" { CarBoardShot() }
                else if name == "ayar-silinen" { TrashShot() }
                else if name == "ayar-psahne" { NavigationView { CarScenePage(PackFace.tomb).navigationTitle("Anıtkabir ve araba").navigationBarTitleDisplayMode(.inline) }.navigationViewStyle(.stack) }
                else if name.hasPrefix("ayar-pa") && name != "ayar-pa" { Pack10Shot(name: name) }
                else if name.hasPrefix("ayar-p8") { Pack8Shot(name: name) }
                else if name.hasPrefix("ayar-p7") { Pack7Shot(name: name) }
                else if name.hasPrefix("ayar-p6") { Pack6Shot(name: name) }
                else if name.hasPrefix("ayar-p5") { PackShot(name: name) }
                else if name == "ayar-iller" { CityListPage() }
                else if ["ayar-arac", "ayar-yer", "ayar-yeni", "ayar-hafta"].contains(name) { PackThreeShot(name: name) }
                else if name == "ayar-widgetlar", #available(iOS 17.0, *) { ModesShot() }
                else if name == "hava-ay" { WxMonthShot() }
                else if name == "hava-apple" { AppleWxPage() }
                else if name == "hava-islem" { OpShot() }
                else if name.hasPrefix("hava") { WeatherSettings(m: Model.shared, acc: acc, only: WeatherSettings.Page(rawValue: sub)) }
                else { WatchSettings(m: Model.shared, acc: acc, bgRev: $rev, only: WatchSettings.Page(rawValue: sub)) }
            }
            .navigationTitle(sub.isEmpty ? (name == "hava" ? "Hava ve güncelleme" : "Saat ayarları") : "").navigationBarTitleDisplayMode(.inline)
        }.navigationViewStyle(.stack)
    }
}

/// Denetim görüntüsü: geçen ayın sayfası
private struct WxMonthShot: View {
    @State private var m: WxHistory.Month?
    var body: some View {
        Group { if let m = m { WxMonthPage(month: m) } else { ProgressView() } }
            .task {
                await WxHistory.fill(39.94, 32.94)
                let a = WxHistory.months(WxHistory.all)
                m = a.count > 1 ? a[1] : a.first
            }
    }
}

/// Denetim görüntüsü: örnek işlem kayıtları
private struct OpShot: View {
    static let lines = ["14:31 Tamam: Hava durumu saate gönderildi. ·arka plan", "14:31 Gönderim başladı (arka planda)", "14:02 Kayaş kadranda hazır: yalnız hava gönderiliyor ·arka plan",
                        "13:40 Tamam: Kadran ve hava durumu saate gönderildi. [212 KB]", "13:38 Hava değişti: kadran yenilenecek", "13:05 Sinyal zayıf (-88 dBm): yalnız hava gitti, kadran telefon yaklaşınca · arka plan",
                        "12:30 Hata: bağlantı kurulamadı (zaman aşımı). Saatin ekranını açıp tekrar dene", "12:01 Tamam: Hava durumu saate gönderildi.", "11:31 Tamam: Hava durumu saate gönderildi.",
                        "10:12 Tamam: Cevapsız (2) gönderildi", "09:20 Saat şarjdan alındı (%96)", "08:05 Hava alınamadı (konum ya da internet yanıt vermedi)", "07:30 Gündüz kadranına dönülüyor: Uzun rakam", "23:59 Atlandı: meşgul"]
    var body: some View {
        let a = OpLog.plainDay(OpShot.lines)
        return Form { Section { ForEach(a) { PlainRow(p: $0) } } header: { Text("27 Aralık") } footer: { Text(OpLog.summary(a)) } }
    }
}
