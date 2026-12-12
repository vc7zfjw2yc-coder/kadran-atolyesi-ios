import SwiftUI
import UserNotifications

/// Market ve fatura özeti. Veriler Araçlarım uygulamasından "Saate gönder" ile
/// kadranatolyesi://harcama?d=<base64 JSON> bağlantısıyla gelir. Design: Ali Kıyak
enum Money {
    struct Bill: Codable { var n: String; var a: Double; var due: String }
    struct Market: Codable { var month: String; var total: Double; var prev: Double?; var prevSame: Double?; var count: Int? }
    struct Bills: Codable { var month: String; var monthTotal: Double; var bills: [Bill] }

    static let kMarket = "moneyMarket", kBills = "moneyBills"
    static var remindDays: Int {
        get { UserDefaults.standard.object(forKey: "moneyRemind") as? Int ?? 3 }
        set { UserDefaults.standard.set(newValue, forKey: "moneyRemind"); scheduleReminders() }
    }

    static var market: Market? { load(kMarket) }
    static var bills: Bills? { load(kBills) }
    private static func load<T: Decodable>(_ k: String) -> T? {
        guard let d = UserDefaults.standard.data(forKey: k) else { return nil }
        return try? JSONDecoder().decode(T.self, from: d)
    }

    /// Bağlantıyı işler; kullanıcıya gösterilecek mesajı döndürür (bizim bağlantı değilse nil).
    static func handle(_ url: URL) -> String? {
        guard url.scheme == "kadranatolyesi", url.host == "harcama",
              let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "d" })?.value,
              let data = Data(base64Encoded: q.replacingOccurrences(of: " ", with: "+")),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let kind = obj["kind"] as? String ?? ""
        if kind == "market", let m = try? JSONDecoder().decode(Market.self, from: data) {
            UserDefaults.standard.set(data, forKey: kMarket)
            return "Market harcaması alındı: bu ay \(tl(m.total))"
        }
        if kind == "bills", let b = try? JSONDecoder().decode(Bills.self, from: data) {
            UserDefaults.standard.set(data, forKey: kBills)
            scheduleReminders()
            return "Faturalar alındı: bu ay \(tl(b.monthTotal)), yaklaşan \(upcoming(b).count)"
        }
        return "Gelen bilgi okunamadı."
    }

    static func tl(_ v: Double) -> String {
        let f = NumberFormatter(); f.locale = Locale(identifier: "tr_TR"); f.numberStyle = .decimal; f.maximumFractionDigits = 0
        return (f.string(from: NSNumber(value: v.rounded())) ?? "\(Int(v))") + " ₺"
    }

    static func date(_ s: String) -> Date? {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = .current
        return f.date(from: s)
    }
    static func daysLeft(_ s: String) -> Int? {
        guard let d = date(s) else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day
    }
    static func shortDate(_ s: String) -> String {
        guard let d = date(s) else { return s }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMM"
        return f.string(from: d)
    }

    static func upcoming(_ b: Bills) -> [Bill] {
        b.bills.filter { (daysLeft($0.due) ?? -1) >= 0 }.sorted { $0.due < $1.due }
    }

    /// Kadrandaki satırlar
    static func faceLines() -> [(String, UIColor)] {
        var out: [(String, UIColor)] = []
        let ym = String(ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate]).prefix(7))
        if let m = market, m.month == ym {
            var t = "Market \(tl(m.total))"
            if let p = m.prevSame, p > 0 {
                let pc = Int(((m.total - p) / p * 100).rounded())
                t += pc >= 0 ? "  ▲%\(pc)" : "  ▼%\(-pc)"
            }
            out.append((t, UIColor(red: 0.55, green: 0.85, blue: 1, alpha: 1)))
        } else if market != nil {
            out.append(("Market 0 ₺", UIColor(red: 0.55, green: 0.85, blue: 1, alpha: 1)))
        }
        if let b = bills {
            let monthTot = b.month == ym ? b.monthTotal : 0
            // Fatura Takip'te ödendi bilgisi yok: son ödeme günü geçmemiş faturalar "yaklaşan" sayılır
            if let next = upcoming(b).first, let d = daysLeft(next.due) {
                let when = d == 0 ? "bugün" : d == 1 ? "yarın" : shortDate(next.due)
                let col = d == 0 ? UIColor(red: 1, green: 0.42, blue: 0.42, alpha: 1) : d <= remindDays ? UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1) : UIColor(white: 0.92, alpha: 1)
                out.append(("\(next.n) \(tl(next.a)) · \(when)", col))
                out.append(("Fatura bu ay \(tl(monthTot))", UIColor(white: 0.75, alpha: 1)))
            } else {
                out.append(("Fatura bu ay \(tl(monthTot)) ✓", UIColor(red: 0.5, green: 0.9, blue: 0.6, alpha: 1)))
            }
        }
        return out
    }

    /// Ödenmemiş faturalar için iPhone bildirimi kurar; saat iPhone bildirimlerini gösterdiği için saate de gelir.
    static func scheduleReminders() {
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            c.removePendingNotificationRequests(withIdentifiers: reqs.map(\.identifier).filter { $0.hasPrefix("fatura-") })
            guard let b = bills else { return }
            c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
                guard ok else { return }
                let cal = Calendar.current
                for (i, bill) in upcoming(b).enumerated() {
                    guard let due = date(bill.due) else { continue }
                    for back in Set([remindDays, 0]) {
                        guard let day = cal.date(byAdding: .day, value: -back, to: due),
                              let fire = cal.date(bySettingHour: 10, minute: 0, second: 0, of: day), fire > Date() else { continue }
                        let n = UNMutableNotificationContent()
                        n.title = back == 0 ? "\(bill.n) faturası bugün son gün" : "\(bill.n) faturası \(back) gün sonra"
                        n.body = "\(tl(bill.a)) · son ödeme \(shortDate(bill.due))"
                        n.sound = .default
                        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                        c.add(UNNotificationRequest(identifier: "fatura-\(i)-\(back)", content: n,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
                    }
                }
            }
        }
    }
}

/// Araçlar › Market ve faturalar
struct MoneyView: View {
    @ObservedObject var m: Model
    @State var remind = Money.remindDays
    let acc = Color(red: 0.62, green: 0.48, blue: 1)

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    card {
                        Text("Market").font(.headline)
                        if let mk = Money.market {
                            row("Bu ay", Money.tl(mk.total))
                            if let p = mk.prevSame { row("Geçen ay aynı gün", Money.tl(p)) }
                            if let p = mk.prev { row("Geçen ay toplam", Money.tl(p)) }
                            if let n = mk.count { row("Fiş sayısı", "\(n)") }
                        } else {
                            Text("Araçlarım › Market Fişlerim'de sağ alttaki ⌚ Saate düğmesine dokun.").font(.footnote).foregroundColor(.gray)
                        }
                    }
                    card {
                        Text("Faturalar").font(.headline)
                        if let b = Money.bills {
                            row("Bu ayın faturaları", Money.tl(b.monthTotal))
                            if Money.upcoming(b).isEmpty { Text("Son ödeme günü yaklaşan fatura yok ✓").foregroundColor(.green) }
                            ForEach(Array(Money.upcoming(b).enumerated()), id: \.offset) { _, x in
                                let d = Money.daysLeft(x.due) ?? 99
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(x.n)
                                        Text("Son ödeme \(Money.shortDate(x.due))").font(.caption).foregroundColor(d < 0 ? .red : d <= remind ? .orange : .gray)
                                    }
                                    Spacer()
                                    Text(Money.tl(x.a)).bold()
                                }
                            }
                        } else {
                            Text("Fatura Takip'te faturayı \"Son ödeme tarihi\" ile gir, üstteki ⌚ Saate düğmesine dokun.").font(.footnote).foregroundColor(.gray)
                        }
                    }
                    card {
                        Toggle("Kadranda göster", isOn: $m.d.showMoney).tint(acc)
                        Stepper("Uyarı: son günden \(remind) gün önce", value: $remind, in: 1...10)
                            .onChange(of: remind) { Money.remindDays = $0 }
                        Text("Son ödeme gününden önce ve son gün saat 10:00'da uyarı gelir. Saatte görmek için KIE OS'ta Kadran Atölyesi bildirimlerine izin ver. Son ödeme günü geçen fatura listeden kendiliğinden düşer. Yeni fatura girince Fatura Takip'ten yeniden gönder.").font(.footnote).foregroundColor(.gray)
                    }
                    Text("Design: Ali Kıyak").font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity)
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Market ve faturalar").navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10, content: c)
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(white: 0.1)).clipShape(RoundedRectangle(cornerRadius: 16))
    }
    func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a).foregroundColor(.gray); Spacer(); Text(b).bold() }
    }
}
