import Foundation

/// Günün sözü: atasözleri ve Ali'nin kendi sözleri. Yönetici: Ali Kıyak
enum Saying {
    private static var ud: UserDefaults { .standard }
    static let most = 100, longest = 110
    static var own: [String] { get { ud.stringArray(forKey: "sozBenim") ?? [] } set { ud.set(newValue, forKey: "sozBenim"); PackFace.changed(PackFace.saying) } }
    static var onlyOwn: Bool { get { ud.bool(forKey: "sozYalniz") } set { ud.set(newValue, forKey: "sozYalniz"); PackFace.changed(PackFace.saying) } }
    /// "Başka göster" kaç kez basıldı
    static var skip: Int { get { ud.integer(forKey: "sozAtla") } set { ud.set(newValue, forKey: "sozAtla"); PackFace.changed(PackFace.saying) } }
    static func clean(_ t: String) -> String { String(t.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ").prefix(longest)) }
    /// Gün sabah 06:00'da döner: gece kadran yenilenmesin
    static func today(_ now: Date = Date()) -> (text: String, mine: Bool) {
        let day = (Calendar.current.ordinality(of: .day, in: .era, for: now.addingTimeInterval(-6 * 3600)) ?? 0) + skip, o = own
        if !o.isEmpty, onlyOwn || day % 3 == 0 { return (o[(onlyOwn ? day : day / 3) % o.count], true) }
        // 73 adım: bütün sözler bitmeden aynı söz gelmez (sayıları aralarında asal)
        return (list[day * 73 % list.count], false)
    }
    static let list: [String] = """
    Damlaya damlaya göl olur.
    Sakla samanı, gelir zamanı.
    Ak akçe kara gün içindir.
    Ayağını yorganına göre uzat.
    Acele işe şeytan karışır.
    Bugünün işini yarına bırakma.
    Tatlı dil yılanı deliğinden çıkarır.
    Gülü seven dikenine katlanır.
    Birlikten kuvvet doğar.
    Bir elin nesi var, iki elin sesi var.
    Emek olmadan yemek olmaz.
    Sabreden derviş muradına ermiş.
    Sabrın sonu selamettir.
    İşleyen demir ışıldar.
    Ağaç yaşken eğilir.
    Dost kara günde belli olur.
    Dost acı söyler.
    Komşu komşunun külüne muhtaçtır.
    Ev alma, komşu al.
    Gün doğmadan neler doğar.
    Bakarsan bağ, bakmazsan dağ olur.
    Ne ekersen onu biçersin.
    Rüzgâr eken fırtına biçer.
    Akıl akıldan üstündür.
    Akıl yaşta değil, baştadır.
    Akılsız başın cezasını ayaklar çeker.
    Bin bilsen de bir bilene danış.
    Sora sora Bağdat bulunur.
    Danışan dağı aşmış, danışmayan düz yolda şaşmış.
    Söz gümüşse sükût altındır.
    İki dinle, bir söyle.
    Bin düşün, bir söyle.
    Bin ölç, bir biç.
    Boğaz dokuz boğumdur.
    Dilin kemiği yoktur.
    Ağızdan çıkan söz, yaydan çıkan ok gibidir.
    Doğru söyleyeni dokuz köyden kovarlar.
    Yalancının mumu yatsıya kadar yanar.
    Güneş balçıkla sıvanmaz.
    Minareyi çalan kılıfını hazırlar.
    Mızrak çuvala sığmaz.
    Üzüm üzüme baka baka kararır.
    Körle yatan şaşı kalkar.
    Bana arkadaşını söyle, sana kim olduğunu söyleyeyim.
    Aslan yattığı yerden belli olur.
    Ayinesi iştir kişinin, lafa bakılmaz.
    Lafla peynir gemisi yürümez.
    Çok laf yalansız, çok mal haramsız olmaz.
    Boş çuval ayakta durmaz.
    Aç ayı oynamaz.
    Can boğazdan gelir.
    Güvenme varlığa, düşersin darlığa.
    Az veren candan, çok veren maldan.
    Veren el, alan elden üstündür.
    İyilik yap, denize at; balık bilmezse Hâlik bilir.
    İyiliğe iyilik her kişinin kârı, kötülüğe iyilik er kişinin kârı.
    Bir fincan kahvenin kırk yıl hatırı vardır.
    Gönül ne kahve ister ne kahvehane, gönül sohbet ister, kahve bahane.
    Misafir umduğunu değil, bulduğunu yer.
    Misafir on kısmetle gelir, birini yer, dokuzunu bırakır.
    Kalp kalbe karşıdır.
    Gönülden gönüle yol vardır.
    Gözden ırak olan gönülden de ırak olur.
    Göz görmeyince gönül katlanır.
    İki gönül bir olunca samanlık seyran olur.
    Yuvayı dişi kuş yapar.
    Ana gibi yâr, Bağdat gibi diyar olmaz.
    Ağlarsa anam ağlar, gerisi yalan ağlar.
    Cennet anaların ayağı altındadır.
    Baba oğluna bir bağ bağışlamış, oğul babaya bir salkım üzüm vermemiş.
    Kuzguna yavrusu şahin görünür.
    Kirpi yavrusunu pamuğum diye sever.
    Armut dibine düşer.
    Et tırnaktan ayrılmaz.
    Kol kırılır yen içinde kalır.
    Her yokuşun bir inişi vardır.
    Her inişin bir yokuşu vardır.
    Her gecenin bir sabahı vardır.
    Her şeyin yenisi, dostun eskisi.
    Her kuşun eti yenmez.
    Her koyun kendi bacağından asılır.
    Her horoz kendi çöplüğünde öter.
    Her işin başı sağlık.
    Sağlık varlıktan yeğdir.
    Güneş girmeyen eve doktor girer.
    Ayağını sıcak tut, başını serin; gönlünü ferah tut, düşünme derin.
    Erken kalkan yol alır.
    Sabahın kısmeti akşamın kısmetinden çoktur.
    Bugünkü tavuk, yarınki kazdan iyidir.
    Son gülen iyi güler.
    Zararın neresinden dönülse kârdır.
    Bir musibet bin nasihatten iyidir.
    Su testisi su yolunda kırılır.
    Taşıma su ile değirmen dönmez.
    Su uyur, düşman uyumaz.
    Durgun su derin akar.
    Akan su yosun tutmaz.
    Yuvarlanan taş yosun tutmaz.
    Denize düşen yılana sarılır.
    Sütten ağzı yanan yoğurdu üfleyerek yer.
    Eğri oturalım, doğru konuşalım.
    Dereyi görmeden paçayı sıvama.
    Doğmamış çocuğa don biçilmez.
    Ayıyı vurmadan postunu satma.
    Dağ dağa kavuşmaz, insan insana kavuşur.
    Dağ ne kadar yüce olsa yol üstünden aşar.
    Kervan yolda düzülür.
    İt ürür, kervan yürür.
    Meyve veren ağaç taşlanır.
    Ağaca dayanma kurur, insana dayanma ölür.
    Ağaç yaprağıyla gürler.
    Yalnız taş duvar olmaz.
    Bir çiçekle bahar olmaz.
    İki karpuz bir koltuğa sığmaz.
    İki cambaz bir ipte oynamaz.
    Nerede birlik, orada dirlik.
    Horozu çok olan köyün sabahı geç olur.
    Sürüden ayrılanı kurt kapar.
    Kurt dumanlı havayı sever.
    Kurt kocayınca köpeklerin maskarası olur.
    Tilkinin dönüp dolaşacağı yer kürkçü dükkânıdır.
    Kedi uzanamadığı ciğere mundar der.
    Kediye ciğer emanet edilmez.
    Balık baştan kokar.
    Ak koyun, kara koyun geçit başında belli olur.
    Atılan ok geri dönmez.
    At binenin, kılıç kuşananın.
    At ölür meydan kalır, yiğit ölür şan kalır.
    Yiğidi öldür, hakkını yeme.
    Yiğit lakabıyla anılır.
    Er olan ekmeğini taştan çıkarır.
    El elden üstündür, ta arşa kadar.
    El eli yıkar, iki el yüzü yıkar.
    El ile gelen düğün bayram.
    Elin ağzı torba değil ki büzesin.
    Eski dost düşman olmaz.
    Eskiye rağbet olsa bitpazarına nur yağardı.
    Az tamah çok ziyan getirir.
    Azıcık aşım, kaygısız başım.
    Aza kanaat etmeyen çoğu bulamaz.
    Borç yiğidin kamçısıdır.
    Borçlu ölmez, benzi sararır.
    Dostluk başka, alışveriş başka.
    Hesapsız kasap, ya bıçak kırar ya masat.
    Hazıra dağ dayanmaz.
    Har vurup harman savurma.
    Harman yel ile, düğün el ile.
    Ucuz etin yahnisi yavan olur.
    Pahalıdır, vardır hikmeti; ucuzdur, vardır illeti.
    Perşembenin gelişi çarşambadan bellidir.
    Mart kapıdan baktırır, kazma kürek yaktırır.
    Ağustosta gölge kovan, zemheride karnın ovar.
    Yazın gölge hoş, kışın çuval boş.
    Yağmur yağarken küpünü doldur.
    Demir tavında dövülür.
    Keskin sirke küpüne zarar.
    Öfkeyle kalkan zararla oturur.
    Ateş düştüğü yeri yakar.
    Ateş olmayan yerden duman çıkmaz.
    Kaşıkla verip sapıyla gözünü çıkarma.
    Besle kargayı, oysun gözünü.
    Gülme komşuna, gelir başına.
    Kazma kuyuyu, kendin düşersin.
    Eden bulur.
    Alma mazlumun ahını, çıkar aheste aheste.
    Hak yerde kalmaz.
    Haklı söz haksızı Bağdat'tan çevirir.
    Kul kusursuz olmaz.
    Kusursuz dost arayan dostsuz kalır.
    Kul sıkışmayınca Hızır yetişmez.
    Kısmetinde ne varsa kaşığında o çıkar.
    Tek kanatla kuş uçmaz.
    Garip kuşun yuvasını Allah yapar.
    Umut fakirin ekmeğidir.
    Çıkmadık candan umut kesilmez.
    Çivi çiviyi söker.
    Çalma elin kapısını, çalarlar kapını.
    Çobansız koyunu kurt kapar.
    Bal tutan parmağını yalar.
    Bal bal demekle ağız tatlanmaz.
    Arı bal alacak çiçeği bilir.
    Bülbülü altın kafese koymuşlar, ah vatanım demiş.
    Taş yerinde ağırdır.
    Vakit nakittir.
    Geç olsun da güç olmasın.
    Geçmişe mazi, yenmişe kuzu derler.
    Tekkeyi bekleyen çorbayı içer.
    Terzi kendi söküğünü dikemez.
    Mum dibine ışık vermez.
    Kendi düşen ağlamaz.
    Havlayan köpek ısırmaz.
    Zorla güzellik olmaz.
    Zahmetsiz rahmet olmaz.
    Öğrenmenin yaşı yoktur.
    Bilmemek ayıp değil, öğrenmemek ayıp.
    Alim unutmuş, kalem unutmamış.
    Büyük lokma ye, büyük söz söyleme.
    """.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
}
