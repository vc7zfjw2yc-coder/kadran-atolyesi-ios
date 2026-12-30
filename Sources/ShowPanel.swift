import SwiftUI
import UIKit

/// "Kadranda görünenler" sayfası: Göster, Yazı, Boyut, Simge. Uzun açıklamalar ⓘ ile açılır. Yönetici: Ali Kıyak
extension ContentView {
    /// Mor seçmeli bölüm düğmeleri
    func seg(_ items: [String], _ sel: Int, _ set: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                Button { set(i) } label: {
                    Text(items[i]).font(.system(size: 14.5, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundColor(sel == i ? Color.white : Color.tone(0.72))
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(RoundedRectangle(cornerRadius: 11).fill(sel == i ? ContentView.violet : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(sel == i ? .isSelected : [])
            }
        }
        .padding(4).background(RoundedRectangle(cornerRadius: 14).fill(Color.tone(0.17)))
    }

    /// Araçlar sayfasındaki renk seçimi
    var lookCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            group("Görünüm")
            card {
                HStack(spacing: 13) {
                    rowIcon("circle.lefthalf.filled", Color(white: 0.12))
                    Text("Uygulama rengi").font(.system(size: 17, weight: .medium))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14).frame(height: 54)
                seg(Look.names, look) { look = $0 }.padding(.horizontal, 14).padding(.bottom, 14)
            }
            Text("Otomatik, telefonun ayarına uyar.").font(.caption).foregroundColor(.gray).padding(.horizontal, 6)
        }
    }

    func hint(_ t: String) -> some View {
        Text(t).font(.footnote).foregroundColor(Color.tone(0.7)).fixedSize(horizontal: false, vertical: true)
    }
    /// Satırın altındaki ek ayarlar
    func under<V: View>(@ViewBuilder _ v: () -> V) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 10, content: v)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 59).padding(.trailing, 14).padding(.bottom, 13))
    }
    func tg(_ icon: String, _ color: Color, _ title: String, _ on: Binding<Bool>, info: String? = nil) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 13) {
                rowIcon(icon, color)
                HStack(spacing: 2) {
                    Text(title).font(.system(size: 17, weight: .medium)).lineLimit(1).minimumScaleFactor(0.75)
                    if info != nil {
                        Button {
                            if infoOpen.contains(title) { infoOpen.remove(title) } else { infoOpen.insert(title) }
                        } label: {
                            Image(systemName: "info.circle").font(.system(size: 17)).foregroundColor(Color.tone(0.6))
                                .frame(width: 34, height: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).accessibilityLabel(title + " açıklaması")
                    }
                }
                Spacer(minLength: 0)
                Toggle(title, isOn: on).labelsHidden().tint(ContentView.violet)
            }
            .padding(.horizontal, 14).frame(height: 56)
            if let t = info, infoOpen.contains(title) { under { hint(t) } }
        })
    }

    var showPage: AnyView { AnyView(showPageBody) }
    @ViewBuilder private var showPageBody: some View {
        switch showTab {
        case 1: textPage
        case 2: sizePage
        case 3: card { VStack(alignment: .leading, spacing: 12) { simgelerContent }.padding(14).frame(maxWidth: .infinity, alignment: .leading) }.padding(.top, 8)
        case 4: card { VStack(alignment: .leading, spacing: 12) { panelContent(.ogeler) }.padding(14).frame(maxWidth: .infinity, alignment: .leading) }.padding(.top, 8)
        default: showToggles
        }
    }

    var showToggles: AnyView { AnyView(showTogglesBody) }
    @ViewBuilder private var showTogglesBody: some View {
        if (Gallery.name(m.d.template) ?? "").hasPrefix("Meşhur yer") { landmarkCard }
        if Glass.isGlass(m.d.template), !Glass.scenes.contains(Gallery.name(m.d.template) ?? "") { glassCard }
        VStack(alignment: .leading, spacing: 10) {
            group("Bu kadrana ekle")
            ExtraCard(m: m, row: { k, on in tg(k.icon, k.color, k.name, on) }, line: AnyView(line), wrap: { v in card { v } })
        }
        if Renderer.bare(m.d.template) { AnyView(DisclosureGroup("Öbür kadranların ayarı") { AnyView(commonCards) }.tint(ContentView.violet)) } else { AnyView(commonCards) }
        Text("Kalabalık kadranlarda hepsi birden açıkken saat siyah ekranda kalabilir; öyle olursa birini kapat.")
            .font(.caption).foregroundColor(.gray).padding(.horizontal, 6)
    }
    @ViewBuilder private var commonCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            group("Temel")
            baseCard
            group("Hava")
            wxCard
        }
        VStack(alignment: .leading, spacing: 10) {
            group("Telefon")
            phoneCard
            group("Konum")
            placeCard
            group("Para")
            moneyCard
        }
    }

    var landmarkCard: AnyView { AnyView(landmarkCardBody) }
    private var landmarkCardBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            group("Meşhur yer")
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        Task {
                            _ = await Landmark.next()
                            await MainActor.run { m.render(); m.send() }
                        }
                    } label: { Label("Başka bir meşhur yer göster" + (Landmark.title.isEmpty ? "" : " (şu an: \(Landmark.title))"), systemImage: "arrow.triangle.2.circlepath") }
                    hint("Beğenmediğin yer bir daha seçilmez; aynı yerdeki sıradaki bilinen yer gelir ve kadran saate gönderilir.")
                    Picker("Meşhur yer", selection: Binding(get: { Landmark.semtMode ? 1 : 0 }, set: { v in
                        Landmark.semtMode = v == 1; m.objectWillChange.send()
                        Task { if await Landmark.refreshIfNeeded() { await MainActor.run { m.render(); m.send() } } }
                    })) { Text("İlçenin").tag(0); Text("Semtin").tag(1) }.pickerStyle(.segmented)
                    hint("Semtin: bulunduğun semtin yakınındaki (3 km) en bilinen yer; semt değişince yenilenir. Semtte bilinen yer yoksa ilçenin meşhur yeri gelir.")
                }
                .padding(14)
            }
        }
    }

    var baseCard: some View {
        card {
            tg("calendar", .red, "Tarih", $m.d.date)
            line
            tg("figure.walk", .green, "Adım", $m.d.steps)
            line
            tg("heart.fill", .pink, "Nabız", $m.d.heart)
            line
            tg("battery.100", .green, "Pil", $m.d.battery)
        }
    }

    static let liveHelp = "Kadranın içine yazılır, 30 dakikada bir yenilenir (telefon saatin yakınındayken). Telefon şarja takılınca, çıkarılınca ya da pil %20'nin altına düşünce kadran beklemeden yenilenir."

    var wxCard: some View {
        card {
            tg("cloud.fill", .blue, "Hava durumu", $m.d.showWeather)
            line
            tg("arrow.clockwise", .indigo, "Güncelleme saati", $m.d.wxShort, info: WxHelp.short)
            line
            tg("text.alignleft", Color(white: 0.56), "Uzun güncelleme yazısı", $m.d.showWxTime, info: "Kadranın altında \"Hava güncellendi 20:30\" yazar. " + WxHelp.stamp)
            if m.d.showWxTime {
                under { Toggle("Saati kadran yüklemeden yenile", isOn: $m.d.wxStamp).tint(ContentView.violet).font(.subheadline) }
            }
            line
            tg("cloud.rain.fill", .cyan, "İlk yağış saati", $m.d.showRain, info: ContentView.liveHelp)
        }
    }

    var phoneCard: some View {
        card {
            tg("phone.fill", .green, "Cevapsız arama",
               Binding(get: { m.d.showMissed }, set: { v in MissedCalls.count = 0; m.d.showMissed = v; m.missedChanged() }),
               info: "Cevapsız arama gelince \"Hava güncellendi\" satırının yerinde sayısı yazar. Reddettiğin aramalar da sayılır, arayanın adı yazılamaz. Uygulamayı açınca ya da birini arayınca sıfırlanır. Telefon uygulamasını açınca da sıfırlansın istersen: Kestirmeler › Otomasyon › + › Uygulama › Telefon, \"Açıldığında\" ve \"Hemen Çalıştır\"; eylem olarak \"Cevapsızı sıfırla\"yı seç. Ayarlar'da otomatik güncelleme ve \"Hava durumunu arka planda canlı tut\" açık olmalı.")
            line
            tg("iphone", Color(white: 0.56), "Telefon simgesi", $m.d.showTel,
               info: "Alt tuşun yanında durur. Saat, kadrandaki simgelere dokunmayı desteklemiyor: saatin ayarlarından alt tuşun işlevini Telefon yaparsan o tuşa basınca arama ekranı açılır. Değiştirince bir kez Saate gönder.")
            line
            tg("battery.100", .green, "Telefonun pili",
               Binding(get: { m.d.showTelPil }, set: { v in m.d.showTelPil = v; UIDevice.current.isBatteryMonitoringEnabled = true }),
               info: ContentView.liveHelp)
        }
    }

    var placeCard: some View {
        card {
            tg("location.fill", .blue, "Semt bütün kadranlarda", $m.d.showLoc,
               info: "Semt adı her kadranın üst kısmına yazılır, parmağınla sürükleyip yerini değiştirebilirsin. Yer değiştirince yenilenmesi için Ayarlar'da \"Konum değişince kadranı hemen güncelle\" açık olmalı.\n\n" + LiveTextRow.help)
            if m.d.showLoc { under { LiveTextRow(acc: ContentView.violet) } }
            line
            tg("car.fill", .orange, "Arabanın yeri",
               Binding(get: { Car.onFaceOn }, set: { v in Car.onFaceOn = v; m.missedChanged(delay: 0); m.objectWillChange.send() }),
               info: "Süre dolunca yazı kadrandan kalkar, arabanın yeri burada kayıtlı kalır. Kendiliğinden olması için Kestirmeler › Otomasyon › Bluetooth: araban bağlantısı kesilince \"Arabayı park ettim\", bağlanınca \"Arabaya bindim\" eylemini seç.")
            under { CarRows(acc: ContentView.violet, face: Car.onFaceOn) }
        }
    }

    var moneyCard: some View {
        card {
            tg("turkishlirasign", .teal, "Döviz ve altın",
               Binding(get: { m.d.showFx }, set: { v in m.d.showFx = v; if v { FX.fetch { m.render() } } }))
            if m.d.showFx { under { hint(UserDefaults.standard.string(forKey: "fxText") ?? "Kurlar alınıyor…") } }
            line
            tg("cart.fill", .green, "Market ve faturalar", $m.d.showMoney)
        }
    }

    /// Birebir kadranda not yalnız o kadrana eklenir, öbürlerinde hepsinde görünür
    private var noteOn: Binding<Bool> {
        Binding(get: { Renderer.open(m.d, "note", m.d.showNote) }, set: { v in if Renderer.bare(m.d.template) { m.d.setExtra("note", v) } else { m.d.showNote = v } })
    }
    private func noteStyle(_ i: Int) -> some View {
        let on = (m.d.noteFont ?? 0) == i
        return Button { m.d.noteFont = i == 0 ? nil : i } label: {
            Text(i == 0 ? "Kadranın yazısı" : FaceLook.styles[i]).font(.system(size: 14.5, weight: .medium)).padding(.horizontal, 13).frame(height: 36)
                .background(Capsule().fill(on ? ContentView.violet : Color.tone(0.2))).foregroundColor(on ? .white : .uiInk)
        }.buttonStyle(.plain)
    }
    @ViewBuilder private var noteFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Örn. Bugün dişçi 15:00", text: Binding(get: { m.d.noteText ?? "" }, set: { m.d.noteText = String($0.replacingOccurrences(of: "\n", with: " ").prefix(FaceNote.limit)) }), axis: .vertical)
                .lineLimit(1...4).textFieldStyle(.roundedBorder)
            Text("\((m.d.noteText ?? "").count) / \(FaceNote.limit)").font(.caption).foregroundColor(.gray)
            Text("Rengi").font(.subheadline)
            colorRow(Renderer.linkColors, m.d.noteColor ?? 1, 32) { m.d.noteColor = $0 == 1 ? nil : $0 }
            Text("Boyutu").font(.subheadline)
            HStack(spacing: 12) {
                Text("A").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray)
                Slider(value: Binding(get: { m.d.noteSize ?? 1 }, set: { m.d.noteSize = $0 }), in: 0.6...1.8, step: 0.1).tint(ContentView.violet)
                Text("A").font(.system(size: 22, weight: .semibold)).foregroundColor(.gray)
            }
            Text("Yazı stili").font(.subheadline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { ForEach(FaceLook.styles.indices, id: \.self) { i in noteStyle(i) } }.padding(.vertical, 2)
            }
        }
    }

    var textPage: AnyView { AnyView(textPageBody) }
    private var textPageBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            group("Kadrana yazı (1 saat)")
            card { NoteRows(acc: ContentView.violet).padding(14) }
            group("Kalıcı")
            card {
                tg("note.text", .yellow, "Kendi notum", noteOn)
                if noteOn.wrappedValue { under { noteFields } }
            }
            Text("Not, döviz ve sayaç ana ekrandaki önizlemede sürüklenebilir.").font(.caption).foregroundColor(.gray).padding(.horizontal, 6)
        }
    }

    var sizeList: [(String, String)] {
        var a = [("tarih", "Tarih"), ("adim", "Adım"), ("nabiz", "Nabız"), ("pil", "Pil"), ("halka", "Halkalar"), ("kalori", "Kalori"), ("hava", "Hava durumu"), ("havasaat", "Güncelleme yazısı")]
        if m.d.showLoc { a.append(("konum", "Semt")) }
        if Gallery.name(m.d.template) == "Takvimli yığın" { a.append(("takvim", "Takvim yazıları")) }
        return a
    }
    var sizePage: AnyView { AnyView(sizePageBody) }
    private var sizePageBody: some View {
        let list = sizeList
        return VStack(spacing: 10) {
            card {
                ForEach(list.indices, id: \.self) { i in
                    if i > 0 { Rectangle().fill(Color.tone(0.24)).frame(height: 0.7).padding(.leading, 14) }
                    sizeRow(list[i].0, list[i].1).padding(.horizontal, 14).frame(height: 54)
                }
            }
            Text("Kadranda olmayan yazının ayarı bir şey değiştirmez.").font(.caption).foregroundColor(.gray)
        }
        .padding(.top, 8)
    }
}
