import UIKit

/// Tema galerisi, yirminci paket: Ks Pro kadran önerilerinden "Takvim yaprağı" (öneri 13). Yönetici: Ali Kıyak
extension Gallery {
    static let extra20: [(String, String, Build)] = [
        ("Takvim yaprağı", "Dijital", { calendarLeaf($0) }),
    ]

    static let trDaysFull = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]

    // MARK: Takvim yaprağı: üstte kırmızı başlıklı takvim kartı (ay, büyük gün, gün adı), altında büyük saat, en altta canlı hava

    static func calendarLeaf(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(229, 72, 77), paper = col(244, 241, 234), ink = col(27, 27, 31)
        let card = CGRect(x: 48, y: 24, width: CGFloat(W - 96), height: 268)
        let header: CGFloat = 56
        // kart: kağıt rengi, üstü kırmızı
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 26).cgPath); c.clip()
        c.setFillColor(paper.cgColor); c.fill(card)
        c.setFillColor(red.cgColor); c.fillBox(CGRect(x: card.minX, y: card.minY, width: card.width, height: header))
        c.restoreGState()
        // takvim halkaları
        for x in [card.minX + 70, card.maxX - 70] {
            c.setFillColor(UIColor.black.cgColor)
            c.fillDot(in: CGRect(x: x - 7, y: card.minY + 8, width: 14, height: 14))
        }

        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        // ay adı (beyaz, başlığın ortasında)
        let mw = Renderer.wordSet(Renderer.font(2, 28), fullMonthsUpper, .white)
        L.items.append(Renderer.Item(5, mw.imgs, CX - mw.w / 2, Int(card.minY + header / 2) - mw.h / 2 + 4, type: DataType.month, sample: t.month))
        // büyük gün numarası
        let dd = Renderer.digitSet(Renderer.font(2, 140), ink, ink)
        let numCy = Int(card.minY + header) + 92
        L.items.append(Renderer.Item(6, dd.imgs, CX, numCy - dd.h / 2, type: DataType.day, align: Align.center, dw: dd.w, dh: dd.h, sample: t.day))
        // gün adı
        let dw = Renderer.wordSet(Renderer.font(2, 26), trDaysFull, ink)
        L.items.append(Renderer.Item(5, dw.imgs, CX - dw.w / 2, Int(card.maxY) - 22 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        // büyük saat
        let ck = clk(2, 96, W - 80, .white, .white)
        putClock(&L, ck, Int(card.maxY) + 22)
        // canlı hava
        let wy = Int(card.maxY) + 22 + ck.dh + 14
        let n0 = L.items.count
        liveIcon(&L, 52, CX - 78, wy)
        liveTempC(&L, font: 2, size: 38, unitSize: 22, color: .white, x: CX - 16, cy: wy + 26)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        return L
    }
}
