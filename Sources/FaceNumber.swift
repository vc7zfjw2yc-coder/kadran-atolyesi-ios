import Foundation

/// Kadran numaraları: galerideki bölümlerin sırasıyla, 1'den başlayıp boşluksuz gider ("Tum_kadranlar" listesiyle aynı).
/// Kaldırılan kadran numara almaz. Sonradan eklenen kadranlar sondan devam eder.
/// Yönetici: Ali Kıyak
enum FaceNumber {
    private static let order: [Int] = [
        479, 478, 477, 476, 475, 474, 473, 472, 471, 470, 469, 468, 467, 466, 465, 464, 463, 462, 461, 460,
        459, 458, 457, 456, 455, 454, 453, 452, 451, 450, 449, 439, 426, 425, 424, 423, 421, 420, 417, 160,
        13, 429, 427, 409, 279, 275, 270, 269, 268, 266, 263, 257, 256, 248, 163, 401, 395, 377, 354, 316,
        315, 313, 308, 307, 306, 305, 304, 303, 283, 277, 249, 162, 161, 159, 158, 12, 9, 428, 272, 271,
        172, 406, 404, 397, 393, 390, 387, 384, 374, 369, 364, 362, 357, 346, 345, 341, 338, 331, 330, 328,
        327, 278, 276, 252, 244, 201, 199, 192, 190, 185, 184, 183, 182, 171, 168, 480, 418, 416, 415, 414,
        413, 407, 405, 403, 400, 398, 392, 389, 386, 383, 380, 378, 376, 373, 371, 368, 366, 363, 360, 358,
        356, 355, 353, 351, 350, 348, 344, 342, 340, 339, 337, 336, 333, 332, 329, 326, 325, 324, 323, 267,
        265, 259, 258, 253, 200, 189, 188, 186, 181, 180, 179, 178, 177, 176, 175, 173, 170, 169, 410, 408,
        402, 399, 396, 394, 391, 388, 385, 382, 381, 379, 375, 372, 370, 367, 365, 361, 359, 352, 349, 347,
        343, 335, 334, 322, 254, 247, 246, 245, 243, 242, 202, 187, 174, 167, 412, 411, 321, 320, 317, 301,
        300, 299, 298, 297, 285, 281, 280, 264, 255, 241, 198, 197, 125, 124, 123, 122, 121, 120, 119, 118,
        117, 102, 101, 100, 16, 8, 4, 3, 2, 1, 0, 319, 318, 302, 295, 282, 251, 240, 157, 156,
        155, 154, 153, 134, 133, 132, 131, 130, 129, 128, 127, 126, 105, 104, 103, 7, 6, 5, 296, 294,
        293, 292, 291, 284, 195, 194, 193, 233, 232, 231, 216, 215, 214, 239, 238, 237, 221, 220, 230, 229,
        228, 213, 212, 211, 274, 224, 223, 222, 206, 205, 204, 203, 227, 226, 225, 210, 209, 208, 207, 236,
        235, 234, 219, 218, 217, 261, 139, 138, 137, 136, 135, 110, 109, 108, 107, 106, 260, 145, 144, 143,
        142, 141, 140, 114, 113, 112, 111, 15, 14, 149, 148, 147, 146, 116, 115, 17, 448, 447, 446, 445,
        444, 443, 442, 441, 440, 438, 437, 436, 435, 434, 433, 432, 431, 430, 419, 290, 289, 288, 287, 286,
    ]
    /// Ali'nin galeriden kaldırdıkları (25.12.2026). Çizimleri durur: geri istenirse buradan silinip yukarıdaki sıraya eklenir.
    private static let removed: Set<Int> = [
        312,   // Yağmurlu gün
        310,   // Gece havası
        196,   // Fotoğraflı hava
        164,   // Çayır
        152,   // Hava gece
        10,   // Gökyüzü
        422,   // Modüler sade hava
        311,   // Hava şeritli dijital
        309,   // Hava ve gün kartı
        273,   // Hava kartı ve halkalar
        262,   // Turuncu çift pil
        250,   // Güneşli hava
        166,   // Renkli tahmin
        165,   // Dişli hava
        151,   // Hava şeridi
        11,   // Süper Hava
        314,   // Pastel hava
        150,   // Hava minimal
        191,   // Kaleydoskop
    ]
    private static let table: [Int: Int] = {
        var d: [Int: Int] = [:], n = 0
        for t in order { n += 1; d[t] = n }
        for t in Gallery.all.map({ $0.template }).sorted() where d[t] == nil && !removed.contains(t) { n += 1; d[t] = n }
        return d
    }()
    /// Kaldırılmış kadranın numarası yoktur
    static func of(_ template: Int) -> Int? { table[template] }
    /// Adın önüne yazılacak hali: "137 "
    static func label(_ template: Int) -> String { of(template).map { "\($0) " } ?? "" }
    static func hidden(_ template: Int) -> Bool { removed.contains(template) || FaceHide.gone.contains(template) }
}
