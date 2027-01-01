import Foundation
import SwiftUI
import UIKit

/// Araç panosu widget'ı: bilgiler Araçlarım'dan uygulamaya, oradan buraya geçer. Yönetici: Ali Kıyak
struct CarCardState: Hashable {
    var name = "Fiorino", left = 0, km = -1, tl = 0, fills = 0
    /// Aylık rakamların günü, sonra muayene, sigorta, kasko, bakım günleri (1 Ocak 2020'den beri; 0: yok)
    var day = 0, test = 0, cover = 0, casco = 0, care = 0
    var careKm: Int?
    /// Depoda kalan litre
    var liters: Int?
    var showCare = true
    /// Kullanıcının seçtiği araba resminin sürümü (0: ilk resim) ve resmin alınacağı kapı (FaceDoor)
    var pic = 0, port = 0
    /// Plaka varsa ad yerine "#06 ABC 123" diye gelir
    var plate: String? { name.hasPrefix("#") && name.count > 1 ? String(name.dropFirst()) : nil }
    var packed: String {
        let days: [Int] = [left, km, tl, fills, day, test, cover, casco, care]
        var p: [String] = days.map { String($0) }
        p.append(careKm == nil ? "" : String(careKm!))
        p.append(showCare ? "1" : "0")
        p.append(liters == nil ? "" : String(liters!))
        p.append(pic == 0 ? "" : String(pic, radix: 36) + "." + String(port, radix: 36))
        p.append(String(name.prefix(14)))
        return p.joined(separator: "|")
    }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count >= 13 else { return nil }
        let n = p.prefix(9).compactMap { Int($0) }
        guard n.count == 9 else { return nil }
        left = n[0]; km = n[1]; tl = n[2]; fills = n[3]; day = n[4]; test = n[5]; cover = n[6]; casco = n[7]; care = n[8]
        careKm = Int(p[9]); showCare = p[10] == "1"; liters = Int(p[11])
        if p.count >= 14 {   // eski sürümün sakladığı yazıda resim yoktur
            let g = p[12].components(separatedBy: ".")
            if g.count == 2 { pic = Int(g[0], radix: 36) ?? 0; port = Int(g[1], radix: 36) ?? 0 }
            name = p[13...].joined(separator: " ")
        } else { name = p[12] }
    }
    static func date(_ n: Int) -> Date? {
        guard n > 0, let z = Calendar.current.date(from: DateComponents(year: 2020, month: 1, day: 1)) else { return nil }
        return Calendar.current.date(byAdding: .day, value: n, to: z)
    }
    static func away(_ n: Int, _ now: Date) -> Int? {
        let c = Calendar.current
        return date(n).flatMap { c.dateComponents([.day], from: c.startOfDay(for: now), to: $0).day }
    }
    static func num(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "tr_TR"); return f.string(from: NSNumber(value: n)) ?? "\(n)" }
    /// Yeni ayda ilk kayda kadar aylık rakamlar sıfırdır
    func thisMonth(_ now: Date) -> CarCardState {
        guard let d = Self.date(day), !Calendar.current.isDate(d, equalTo: now, toGranularity: .month) else { return self }
        var s = self; s.km = 0; s.tl = 0; s.fills = 0; return s
    }
    struct Spot { var title = "", icon = "", text = "—", near = false, calm = false }
    static func spot(_ title: String, _ icon: String, _ n: Int?) -> Spot {
        guard let n = n else { return Spot(title: title, icon: icon) }
        return Spot(title: title, icon: icon, text: n < 0 ? "Geçti" : n == 0 ? "Bugün" : "\(n) gün", near: n <= 15, calm: n > 120)
    }
    /// Bakım: gün ve km'den hangisi yakınsa o (günde yaklaşık 33 km); kadrandaki gibi yazılır
    func third(_ now: Date) -> Spot {
        guard showCare else { return Self.spot("Kasko", "shield.fill", Self.away(casco, now)) }
        let d = Self.away(care, now)
        guard let k = careKm, d == nil || Double(k) / 33 < Double(d!) else { return Self.spot("Bakım", "wrench.adjustable.fill", d) }
        let r = k < 100 ? k / 10 * 10 : k / 100 * 100
        return Spot(title: "Bakım", icon: "wrench.adjustable.fill", text: k < 0 ? "Geçti" : Self.num(r) + " km", near: k <= 1000, calm: k > 4000)
    }
    private var tank: Spot {
        guard let l = liters else { return Spot(title: "Dolum", icon: "fuelpump.fill", text: km < 0 ? "—" : "\(fills) kez") }
        return Spot(title: "Yakıt", icon: "fuelpump.fill", text: "\(l) L", near: l == 0 || (left > 0 && left <= 30))
    }
    func spots(_ now: Date) -> [Spot] {
        let a = Self.spot("Muayene", "checkmark.shield.fill", Self.away(test, now))
        let b = Self.spot("Sigorta", "doc.text.fill", Self.away(cover, now))
        return [a, b, third(now), tank]
    }
    static let sample: CarCardState = {
        let t = (Calendar.current.dateComponents([.day], from: date(1)!, to: Date()).day ?? 0) + 1
        var s = CarCardState(); s.left = 310; s.km = 1160; s.tl = 2450; s.fills = 3; s.day = t; s.test = t + 220; s.cover = t + 94; s.casco = t + 200; s.care = t + 41; s.liters = 24
        return s
    }()
}
extension TimerLink { static let car = TimerLink("aracpano") }

enum CarLook {
    static let back = Color(red: 0.067, green: 0.071, blue: 0.078), soft = Color(red: 0.604, green: 0.612, blue: 0.639), blue = Color(red: 0.294, green: 0.639, blue: 1)
    static let green = Color(red: 0.204, green: 0.816, blue: 0.416), red = Color(red: 1, green: 0.27, blue: 0.23)
    static let photo: UIImage? = Bundle.main.url(forResource: "ali_arac", withExtension: "png").flatMap { UIImage(contentsOfFile: $0.path) }

    // MARK: kendi araba resmi: uygulamadan bir kez alınır, widget'ın yanında durur
    private static var file: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("widget-arac.png") }
    static func photo(_ s: CarCardState) -> UIImage? {
        guard s.pic > 0, let im = UIImage(contentsOfFile: file.path) else { return photo }
        return im
    }
    static func pull(_ s: CarCardState) async {
        let ud = UserDefaults.standard
        guard s.pic > 0, s.port > 0, ud.integer(forKey: "widgetArac") != s.pic else { return }
        var shelf = FaceShelf()
        shelf.version = UInt32(s.pic); shelf.port = UInt16(s.port)
        guard let d = await FaceDoor.fetch(shelf)?.first, UIImage(data: d) != nil else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard (try? d.write(to: file, options: .atomic)) != nil else { return }
        ud.set(s.pic, forKey: "widgetArac")
    }
}

/// Türk plakası: beyaz zemin, solda mavi TR şeridi. h: yükseklik
struct PlateView: View {
    var text: String, h: CGFloat
    var body: some View {
        HStack(spacing: 0) {
            Text("TR").font(.system(size: h * 0.33, weight: .bold)).foregroundColor(.white)
                .frame(width: h * 0.6, height: h - 3, alignment: .bottom)
                .background(Color(red: 0.043, green: 0.247, blue: 0.647))
            Text(text).font(.system(size: h * 0.68, weight: .bold)).foregroundColor(Color(white: 0.07)).lineLimit(1).fixedSize()
                .padding(.horizontal, h * 0.22)
        }
        .frame(height: h - 3).background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: h * 0.11))
        .padding(0.75).background(RoundedRectangle(cornerRadius: h * 0.14).fill(Color(white: 0.07)))
        .padding(0.75).background(RoundedRectangle(cornerRadius: h * 0.18).fill(Color.white))
    }
}

struct CarHomeView: View {
    var s: CarCardState, now: Date, wide: Bool
    private var car: some View { Group { if let im = CarLook.photo(s) { Image(uiImage: im).resizable().scaledToFit() } } }
    /// Kalan yol; Araçlarım'da hesaplanamıyorsa bu ay gidilen
    private func far(_ m: CarCardState, _ z: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(m.left > 0 || m.km < 0 ? "KALAN YOL" : "GİDİLEN YOL").font(.system(size: 11, weight: .semibold)).foregroundColor(CarLook.soft)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(m.left > 0 ? "\(m.left)" : m.km >= 0 ? CarCardState.num(m.km) : "—").font(.system(size: z, weight: .bold)).foregroundColor(.white)
                Text("KM").font(.system(size: z * 0.47, weight: .semibold)).foregroundColor(CarLook.blue)
            }.lineLimit(1).minimumScaleFactor(0.6)
        }
    }
    private func sum(_ m: CarCardState) -> Text {
        let a = Text("Bu ay ").foregroundColor(CarLook.soft)
        guard m.km >= 0 else { return a + Text("—").foregroundColor(.white) }
        let tl = Text(CarCardState.num(m.tl) + " ₺").bold().foregroundColor(.white), dot = Text(" · ").foregroundColor(CarLook.soft), km = Text(CarCardState.num(m.km) + " km").bold().foregroundColor(.white)
        return a + tl + dot + km
    }
    private func ink(_ p: CarCardState.Spot) -> Color { p.near ? CarLook.red : p.calm ? CarLook.green : .white }
    private func round(_ p: CarCardState.Spot) -> some View {
        let lit = p.near || p.calm
        return VStack(spacing: 1) {
            ZStack {
                Circle().fill(lit ? ink(p).opacity(0.24) : Color.white.opacity(0.13))
                if lit { Circle().strokeBorder(ink(p), lineWidth: 1.5) }
                Image(systemName: p.icon).font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
            }.frame(width: 30, height: 30)
            Text(p.title).font(.system(size: 10.5)).foregroundColor(CarLook.soft)
            Text(p.text).font(.system(size: 12.5, weight: .bold)).foregroundColor(ink(p)).lineLimit(1).minimumScaleFactor(0.7)
        }.frame(maxWidth: .infinity)
    }
    var body: some View {
        let m = s.thisMonth(now), list = m.spots(now)
        if wide {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        far(m, 34)
                        sum(m)
                            .font(.system(size: 11.5)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 3) {
                        car.frame(width: 116, height: s.plate == nil ? 76 : 56)
                        if let t = s.plate { PlateView(text: t, h: 17) }
                    }
                }.padding(.leading, 8).padding(.trailing, 4)
                Spacer(minLength: 0)
                HStack(spacing: 0) { ForEach(0..<4, id: \.self) { round(list[$0]) } }
            }.padding(EdgeInsets(top: 10, leading: 10, bottom: 9, trailing: 10))
        } else {
            VStack(alignment: .leading, spacing: 0) {
                far(m, 30)
                Spacer(minLength: 0)
                car.frame(maxWidth: .infinity).frame(height: s.plate == nil ? 66 : 48)
                if let t = s.plate { PlateView(text: t, h: 17).frame(maxWidth: .infinity).padding(.top, 2) }
                Spacer(minLength: 0)
                HStack {
                    Text(list[2].title).font(.system(size: 11.5)).foregroundColor(CarLook.soft)
                    Spacer(minLength: 4)
                    Text(list[2].text).font(.system(size: 12, weight: .bold)).foregroundColor(ink(list[2])).lineLimit(1)
                }
            }.padding(EdgeInsets(top: 12, leading: 14, bottom: 10, trailing: 14))
        }
    }
}
