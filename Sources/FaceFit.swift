import SwiftUI

/// Yüklemesiz sayaç ve uyarılar hangi kadrana sığıyor. Liste bütün kadranlar çizilerek çıkarıldı (FaceCheck.strips, 30.12.2026),
/// kadranın ilk hâline göredir: sonradan eklenen simge ve yazılar yeri daraltabilir. Yönetici: Ali Kıyak
enum FaceFit {
    static let yes = "Yüklemesiz", no = "Yüklemeli"
    /// Galeri filtresi: kadranın altında yazan satırlarla aynı adlar
    static let filters: [(name: String, test: (Int) -> Bool)] = [
        (yes, { fits($0) }), ("Sayaç ve araba oku", { arrow($0) }), ("Yalnız sayaç", { fits($0) && !arrow($0) }), (no, { !fits($0) }), ("Derece kendiliğinden", { hasTemp($0) })
    ]
    private static let tight: Set<Int> = [
        1, 2, 3, 6, 9, 10, 11, 12, 13, 14, 108, 109, 137, 139, 148, 150, 151, 152, 158, 159,
        160, 161, 162, 163, 164, 165, 166, 167, 168, 170, 171, 172, 174, 186, 190, 195, 196, 201, 204, 205,
        209, 214, 217, 218, 223, 227, 229, 234, 235, 239, 241, 245, 246, 248, 249, 255, 256, 257, 258, 259,
        261, 262, 263, 264, 269, 270, 271, 272, 273, 274, 278, 280, 281, 284, 286, 287, 288, 289, 290, 291,
        298, 299, 300, 308, 311, 322, 331, 334, 335, 340, 345, 347, 349, 352, 354, 365, 367, 370, 372, 374,
        375, 377, 381, 382, 384, 385, 388, 389, 390, 391, 394, 399, 401, 402, 404, 408, 409, 410, 419, 427,
        439, 440, 441, 442, 443, 444, 445, 446, 447, 448, 452, 453, 454, 456, 457, 458, 460, 461, 462, 464,
        465, 466, 470, 471, 473, 474, 477, 478, 481, 482, 483, 486, 489, 490, 501, 505, 506, 513, 532
    ]
    /// Sayaç sığıyor ama arabanın okuna yer yok (30.12.2026, bütün uyarılar açıkken ölçüldü)
    private static let noArrow: Set<Int> = [
        15, 16, 17, 100, 101, 102, 111, 112, 113, 114, 115, 116, 117, 118, 121, 122, 123, 124, 135, 138,
        140, 141, 142, 143, 144, 145, 146, 147, 149, 153, 173, 187, 215, 225, 228, 232, 233, 236, 238, 242,
        251, 252, 253, 260, 282, 293, 297, 303, 321, 323, 357, 369, 393, 395, 417, 423, 424, 425, 426, 428,
        449, 450, 463, 467, 469, 472, 507, 514, 527
    ]
    static func arrow(_ t: Int) -> Bool { fits(t) && !noArrow.contains(t) }
    static func fits(_ t: Int) -> Bool { !HideTimer.apart(t) && !tight.contains(t) }

    /// Derecesi olan (yüklemesiz güncellenen) kadranlar
    private static let temp: Set<Int> = [
        9, 10, 11, 12, 13, 150, 151, 152, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 170, 172,
        173, 174, 175, 186, 187, 188, 195, 196, 201, 208, 214, 218, 223, 227, 245, 246, 247, 248, 249, 250,
        251, 253, 254, 255, 257, 258, 259, 260, 261, 262, 263, 266, 268, 269, 270, 271, 272, 273, 276, 277,
        278, 279, 280, 281, 282, 283, 285, 291, 297, 298, 299, 300, 301, 303, 304, 305, 306, 307, 308, 309,
        310, 311, 312, 313, 314, 315, 316, 317, 321, 322, 323, 325, 326, 327, 331, 334, 335, 338, 343, 344,
        345, 346, 347, 349, 351, 352, 354, 359, 362, 364, 365, 367, 369, 370, 372, 374, 376, 377, 378, 381,
        382, 384, 385, 388, 389, 391, 393, 394, 395, 397, 399, 401, 402, 404, 408, 409, 410, 412, 416, 417,
        418, 419, 422, 423, 424, 425, 426, 427, 428, 429, 430, 431, 432, 433, 434, 435, 436, 437, 438, 439,
        440, 441, 442, 443, 444, 445, 446, 447, 448, 449, 450, 452, 453, 454, 455, 456, 457, 458, 459, 460,
        461, 462, 463, 464, 465, 466, 467, 468, 469, 470, 471, 472, 473, 474, 475, 476, 477, 478, 479, 480,
        481, 482, 483, 485, 486, 487, 488, 489, 490, 501, 505, 506, 507, 509, 510, 511, 512, 513, 514, 532
    ]
    /// Derecesi yok; eklenince de sayaç sığanlar
    private static let tempFits: Set<Int> = [
        5, 103, 105, 120, 126, 127, 128, 129, 130, 131, 132, 133, 134, 136, 154, 155, 156, 157, 180, 185,
        199, 200, 203, 210, 212, 216, 219, 224, 226, 230, 244, 265, 267, 275, 295, 296, 302, 318, 319, 320,
        324, 328, 329, 330, 332, 333, 336, 337, 339, 341, 342, 348, 350, 353, 355, 356, 358, 360, 363, 366,
        368, 371, 373, 380, 383, 386, 387, 392, 398, 400, 403, 405, 407, 411, 413, 414, 415, 421, 484, 503,
        504, 515, 516, 517, 519, 521
    ]
    /// Derecesi yok; eklenince sayaç sığmayanlar
    private static let tempTight: Set<Int> = [
        2, 3, 137, 153, 171, 190, 204, 205, 209, 217, 241, 252, 284, 340, 375, 390
    ]
    static func hasTemp(_ t: Int) -> Bool { temp.contains(t) }
    /// nil: bu kadrana derece eklenmiyor
    static func fitsWithTemp(_ t: Int) -> Bool? { HideTimer.apart(t) ? nil : tempFits.contains(t) ? true : tempTight.contains(t) ? false : nil }
}

/// Galeride kadranın altındaki tek satır. Dokununca açıklaması açılır: altta çok yazı olunca karışıyordu (Ali, 30.12.2026)
struct FaceFitLine: View {
    let template: Int
    let open: () -> Void
    var body: some View {
        let fits = FaceFit.fits(template), arrow = FaceFit.arrow(template)
        Button(action: open) {
            HStack(spacing: 5) {
                Image(systemName: fits ? "checkmark" : "arrow.up").font(.system(size: 11, weight: .bold)).frame(width: 15)
                Text(arrow ? "Yüklemesiz" : fits ? "Yalnız sayaç" : "Yüklemeli").font(.system(size: 13)).lineLimit(1).minimumScaleFactor(0.75)
                Image(systemName: "info.circle").font(.system(size: 12)).foregroundColor(Color.tone(0.5))
                Spacer(minLength: 0)
            }
            .foregroundColor(fits ? Color.okText : Color.tone(0.6))
            .padding(.leading, 4).padding(.vertical, 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Bir kadranda sayacın, araba okunun ve havanın saate nasıl geldiği; kısa cümlelerle. Yönetici: Ali Kıyak
struct FaceInfoSheet: View {
    let face: Gallery.T
    let features: [FaceFeature]
    let choose: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    private func row(_ icon: String, _ title: String, _ text: String, _ good: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(good ? Color.okText : .orange).frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 16, weight: .semibold))
                Text(text).font(.system(size: 15)).foregroundColor(Color.tone(0.7)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
    var body: some View {
        let t = face.template, fits = FaceFit.fits(t), arrow = FaceFit.arrow(t)
        NavigationView {
            Form {
                Section {
                    row("timer", "Yemek, Mola, Çay", fits ? "Hemen saate gelir. Yükleme olmaz." : "Saate gelir ama başlarken ve bitince yükleme olur.", fits)
                    row("car.fill", "Araba oku", arrow ? "Hemen saate gelir. Yükleme olmaz." : "Saate gelir ama başlarken ve bitince yükleme olur.", arrow)
                } header: { Text("Bu kadranda") }
                if FaceFit.hasTemp(t) || !features.isEmpty || fits && FaceFit.fitsWithTemp(t) != nil {
                    Section {
                        if FaceFit.hasTemp(t) { FeatureLine(f: FaceFeature(kind: .live, text: "Derece kendiliğinden")) }
                        else if fits, let f = FaceFit.fitsWithTemp(t) { FeatureLine(f: FaceFeature(kind: f ? .live : .load, text: f ? "Derece eklersen de yüklemesiz kalır" : "Derece eklersen yüklemeli olur")) }
                        ForEach(features.filter { !(FaceFit.hasTemp(t) && $0.text == "Derece kendiliğinden") }) { FeatureLine(f: $0) }
                    } header: { Text("Kadrandaki bilgiler") } footer: {
                        Text("Yeşil: uygulamayı açmadan değişir. Turuncu: kadranı yeniden gönderince değişir." + (features.contains { $0.text.contains("kısa yükleme") } ? " Kısa yükleme: kadran kendiliğinden bir kez yeniden yüklenir, uygulamayı açman gerekmez." : ""))
                    }
                }
                Section {
                    Text("Yüklemesiz: kadranı saate bir kez gönderirsin, sonra sayaç kadranın içinde hemen açılır.")
                    Text("Yüklemeli: saatte kısa süre \"Yükseltiliyor\" yazar, bitince kadranın geri gelir. Telefon saatin yanında olmalı.")
                } header: { Text("Ne demek") }
                Section { Button("Bu kadranı seç") { dismiss(); choose(t) }.frame(maxWidth: .infinity) }
            }
            .navigationTitle(face.name).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } } }
        }
        .navigationViewStyle(.stack)
    }
}
