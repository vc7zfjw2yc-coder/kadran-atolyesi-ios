import SwiftUI

/// Yüklemesiz sayaç ve uyarılar hangi kadrana sığıyor. Liste bütün kadranlar çizilerek çıkarıldı (FaceCheck.strips, 29.12.2026),
/// kadranın ilk hâline göredir: sonradan eklenen simge ve yazılar yeri daraltabilir. Design: Ali Kıyak
enum FaceFit {
    static let yes = "Yüklemesiz sığan", no = "Yüklemesiz sığmayan"
    private static let tight: Set<Int> = [
        1, 2, 3, 6, 9, 10, 11, 12, 13, 14, 108, 109, 137, 139, 148, 150, 151, 152, 153, 158,
        159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 170, 171, 172, 173, 174, 186, 190, 195, 196, 201,
        204, 205, 209, 214, 217, 218, 223, 227, 229, 234, 235, 239, 241, 245, 246, 248, 249, 251, 252, 255,
        256, 257, 258, 259, 260, 261, 262, 263, 264, 269, 270, 271, 272, 273, 274, 278, 280, 281, 282, 284,
        286, 287, 288, 289, 290, 291, 298, 299, 300, 308, 311, 322, 323, 331, 334, 335, 340, 345, 347, 349,
        352, 354, 365, 367, 369, 370, 372, 374, 375, 377, 381, 382, 384, 385, 388, 389, 390, 391, 394, 399,
        401, 402, 404, 408, 409, 410, 419, 427, 439, 440, 441, 442, 443, 444, 445, 446, 447, 448, 452, 453,
        454, 456, 457, 458, 460, 461, 462, 463, 464, 465, 466, 467, 470, 471, 472, 473, 474, 477, 478, 481,
        482, 483, 486, 489, 490, 501, 505, 506, 513, 514
    ]
    static func fits(_ t: Int) -> Bool { !HideTimer.apart(t) && !tight.contains(t) }
}

struct FaceFitLine: View {
    let fits: Bool
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: fits ? "checkmark" : "arrow.triangle.2.circlepath").font(.system(size: 11, weight: .bold)).frame(width: 15)
            Text(fits ? "Yüklemesiz sığar" : "Sığmaz, yüklenerek").font(.system(size: 13)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundColor(fits ? Color.okText : Color.tone(0.6)).padding(.leading, 4)
    }
}
