import UIKit

/// Deneme kadranları: Hava ekranı'nın gökyüzü her hava ve günün her saati için nasıl duruyor, beklemeden bakmak için.
/// Gökyüzü ve durum yazısı sabittir; saat, pil, konum, derece ve tahminler gerçektir. Yönetici: Ali Kıyak
extension Gallery {
    static let catHavaDeneme = "Hava denemesi"

    /// Sabit gökyüzü: hava kodu, gündüz mü, alacakaranlık mı, durum yazısı
    struct HwDemo { let code: Int, day: Bool, twi: Bool, text: String }

    static let extra35: [(String, String, Build)] = [
        ("Deneme: gündüz güneşli", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 0, day: true, twi: false, text: "Güneşli")) }),
        ("Deneme: gündüz parçalı", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 2, day: true, twi: false, text: "Parçalı bulutlu")) }),
        ("Deneme: gündüz bulutlu", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 3, day: true, twi: false, text: "Bulutlu")) }),
        ("Deneme: gündüz yağmurlu", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 63, day: true, twi: false, text: "Yağmurlu")) }),
        ("Deneme: akşam açık", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 0, day: false, twi: true, text: "Açık")) }),
        ("Deneme: akşam parçalı", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 2, day: false, twi: true, text: "Parçalı bulutlu")) }),
        ("Deneme: gece açık", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 0, day: false, twi: false, text: "Açık")) }),
        ("Deneme: gece parçalı", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 2, day: false, twi: false, text: "Parçalı bulutlu")) }),
        ("Deneme: gece bulutlu", catHavaDeneme, { hwScreen($0, demo: HwDemo(code: 3, day: false, twi: false, text: "Bulutlu")) }),
    ]
    static let extra35Names = extra35.map { $0.0 }
}
