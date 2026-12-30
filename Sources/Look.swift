import SwiftUI
import UIKit

/// Uygulamanın rengi: 0 telefona uyar, 1 aydınlık, 2 karanlık. Saatteki kadranı etkilemez. Yönetici: Ali Kıyak
enum Look {
    static let key = "look"
    static let names = ["Otomatik", "Aydınlık", "Karanlık"]
    static func scheme(_ v: Int) -> ColorScheme? { v == 1 ? .light : v == 2 ? .dark : nil }
    /// Açılmış pencereler (alttan gelen sayfalar da) hemen değişsin
    static func apply() {
        let v = UserDefaults.standard.object(forKey: key) as? Int ?? 2
        let style: UIUserInterfaceStyle = v == 1 ? .light : v == 2 ? .dark : .unspecified
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for w in ws.windows where w.overrideUserInterfaceStyle != style { w.overrideUserInterfaceStyle = style }
        }
    }
}

extension Color {
    static func dyn(_ dark: UIColor, _ light: UIColor) -> Color {
        Color(uiColor: UIColor(dynamicProvider: { (t: UITraitCollection) -> UIColor in t.userInterfaceStyle == .light ? light : dark }))
    }
    /// Karanlıktaki gri tonu; aydınlıkta aynı işi gören ton
    static func tone(_ w: CGFloat) -> Color {
        let l: CGFloat
        if w < 0.135 { l = 1 } else if w < 0.3 { l = 0.9 } else if w < 0.5 { l = 0.68 } else if w < 0.8 { l = 0.42 } else { l = 0.22 }
        return dyn(UIColor(white: w, alpha: 1), UIColor(white: l, alpha: 1))
    }
    static let uiInk = dyn(.white, .black)
    static let uiPage = dyn(.black, UIColor(red: 0.95, green: 0.95, blue: 0.97, alpha: 1))
    static let okText = dyn(UIColor(red: 0.49, green: 0.88, blue: 0.65, alpha: 1), UIColor(red: 0.08, green: 0.52, blue: 0.27, alpha: 1))
    static let badText = dyn(UIColor(red: 1, green: 0.54, blue: 0.5, alpha: 1), UIColor(red: 0.8, green: 0.16, blue: 0.13, alpha: 1))
}
