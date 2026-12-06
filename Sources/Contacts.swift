import SwiftUI
import ContactsUI

/// Saatin rehberi (KIE OS'un "Sık kullanılan kişiler" paketi, komut 0x06)
struct Kisi: Codable, Identifiable, Equatable {
    var name: String
    var number: String
    var id: String { name + "|" + number }

    static let max = 50

    /// Paket: [00 00 01 toplam] + her kişi için [01 01 sıra][02 uz ad][03 uz numara]; büyük listeler birden çok pakete bölünür
    static func packets(_ list: [Kisi]) -> [[UInt8]] {
        let items = Array(list.prefix(max))
        let head: [UInt8] = [0, 0, 1, UInt8(items.count)]
        var out: [[UInt8]] = []
        var cur = head
        for (i, k) in items.enumerated() {
            let n = Array(String(k.name.prefix(20)).utf8.prefix(40))
            let t = Array(clean(k.number).utf8.prefix(20))
            let e: [UInt8] = [1, 1, UInt8(i + 1), 2, UInt8(n.count)] + n + [3, UInt8(t.count)] + t
            if cur.count + e.count > 170 && cur.count > head.count { out.append(cur); cur = head }
            cur += e
        }
        out.append(cur)
        return out
    }

    static func clean(_ s: String) -> String {
        String(s.filter { "0123456789+*#()".contains($0) })
    }
}

/// iPhone'un kendi kişi seçicisi (izin istemez, çoklu seçim). Sheet içinde boş ekran bıraktığı için doğrudan UIKit ile açılır.
final class ContactPicker: NSObject, CNContactPickerDelegate {
    static let shared = ContactPicker()
    private var onPick: (([Kisi]) -> Void)?

    func present(_ f: @escaping ([Kisi]) -> Void) {
        onPick = f
        let p = CNContactPickerViewController()
        p.delegate = self
        p.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        p.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.windows.first { $0.isKeyWindow }?.rootViewController ?? scene?.windows.first?.rootViewController
        while let next = top?.presentedViewController { top = next }
        top?.present(p, animated: true)
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
        let list = contacts.compactMap { c -> Kisi? in
            guard let num = c.phoneNumbers.first?.value.stringValue else { return nil }
            var name = CNContactFormatter.string(from: c, style: .fullName) ?? ""
            if name.isEmpty { name = c.organizationName }
            if name.isEmpty { name = num }
            return Kisi(name: name, number: num)
        }
        onPick?(list)
    }
}
