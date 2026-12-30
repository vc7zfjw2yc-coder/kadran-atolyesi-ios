import UIKit

/// Gökyüzü hava 3 ve 3 sabit: Gökyüzü hava 2 ile aynı düzen, arkada Sade gökyüzü'nün gökyüzü resimleri.
/// Hareketli olanda yağmur ve kar düşer, sabit olanda düşmez. Yönetici: Ali Kıyak
extension Gallery {
    static let extra37: [(String, String, Build)] = [
        ("Gökyüzü hava 3", catNewApple7, { ngCloudy($0, moving: true, sky: true, sky3: true) }),
        ("Gökyüzü hava 3 sabit", catNewApple7, { ngCloudy($0, moving: false, sky: true, sky3: true) }),
    ]
    static let extra37Names = extra37.map { $0.0 }
}
