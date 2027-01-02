import SwiftUI
import UserNotifications
import CoreLocation
import PhotosUI
import WidgetKit
import ActivityKit
import UniformTypeIdentifiers
import BackgroundTasks

/// Kadran Atölyesi — Kieslect KS Pro için kendi kadranını tasarla ve gönder. Yönetici: Ali Kıyak
@main
struct KadranApp: App {
    init() {
        if ProcessInfo.processInfo.arguments.contains("-faceCheck") { FaceCheck.run(); exit(0) }
        BackgroundSync.shared.register()
        KrWeather.start()   // hava yenilenince yuvarlak Kr saate de gönderilir
        DispatchQueue.main.async { TimerCard.setUp(); WayCard.setUp(); Modes.setUp(); CarDays.listen(); CarCost.listen(); CarBoard.listen(); ShiftAlarm.listen(); TripCard.listen(); PcSaat.shared.start(); FaceHide.sweep(); HomeWay.setUp(); WaterHook.add = { Water.add($0) }; Water.push(); MonthSum.keep() }   // kilit ekranı kartı ve widget
        AlertActions.setUp()   // bildirimdeki "Saatteki uyarıyı kapat"
        Gallery.EarthPhoto.fetch()   // İnfograf kadranlarındaki gerçek dünya fotoğrafı
        // iOS konum değişince uygulamayı arka planda yeniden başlatırsa ekran açılmaz; konum takibini yeniden kurmak için modeli hemen oluştur
        let d = UserDefaults.standard
        if d.bool(forKey: "followCity") || d.bool(forKey: "followMap") { _ = Model.shared }
        if d.bool(forKey: "keepAwake") {
            _ = Model.shared; KeepAwake.shared.start()
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            // önceki çalışmanın son arka plan kontrolü: uygulama o saatten sonra iPhone tarafından kapatılmış demektir
            if let t = d.object(forKey: "keepTick") as? Date { d.set(f.string(from: t), forKey: "keepPrevTick") }
            d.set(f.string(from: Date()) + (UIApplication.shared.applicationState == .background ? " (iPhone arka planda yeniden başlattı)" : ""), forKey: "keepLaunch")
        }
    }
    var body: some Scene {
        WindowGroup {
            // denetimde sayfa görüntüsü: -sayfa ana / faces / morning …
            if let i = CommandLine.arguments.firstIndex(of: "-sayfa"), i + 1 < CommandLine.arguments.count, !CommandLine.arguments[i + 1].hasPrefix("sekme") {
                if CommandLine.arguments[i + 1] == "telefon", #available(iOS 17.0, *) {
                    AnyView(TimerCheckView())
                } else if CommandLine.arguments[i + 1] == "secici" {
                    let v = SmartView(m: Model.shared)
                    NavigationView { FacePick(faces: v.faces, last: true, design: Model.shared.d, cache: ThumbCache(), pick: .constant(AutoFace.last)) }.navigationViewStyle(.stack)
                } else if CommandLine.arguments[i + 1] == "egzdetay", let w = WorkoutLog.all.first {
                    NavigationView { WorkoutDetail(w: w) }.navigationViewStyle(.stack)
                } else if CommandLine.arguments[i + 1] == "egzpaylas", let w = WorkoutLog.all.first {
                    WorkoutSharePage(w: { var x = w; x.beats = 10; x.beatSum = 1020; x.top = 107; x.kcal = 64; return x }())
                } else if CommandLine.arguments[i + 1] == "halkalar" {
                    let _ = RingFace.sample()
                    ScrollView { RingCards(m: Model.shared, open: { _ in }, openSleep: {}).padding(16) }.background(Color.uiPage.ignoresSafeArea())
                } else if CommandLine.arguments[i + 1] == "halkakadran" {
                    let _ = RingFace.sample()
                    RingFaceSheet(m: Model.shared, name: RingFace.sleep)
                } else if CommandLine.arguments[i + 1] == "tema" {
                    AnyView(ThemePairPage(m: Model.shared))
                } else if CommandLine.arguments[i + 1] == "saglik" {
                    HealthView(m: Model.shared)
                } else if CommandLine.arguments[i + 1] == "hareket" {
                    let _ = MoveView.sample()
                    MoveView(span: CommandLine.arguments.contains("-hafta") ? 1 : 0)
                } else if CommandLine.arguments[i + 1] == "parlaklik" {
                    let _ = LightUse.sample()
                    let _ = MeasureUse.sample()
                    ScrollView { VStack(spacing: 18) { DrainCard(samples: DrainCard.recent()); LightUseCard(); MeasureUseCard() }.padding(18) }.background(Color.uiPage.ignoresSafeArea())
                } else if ["serit", "serit2"].contains(CommandLine.arguments[i + 1]) {
                    let _ = { HideTimer.on = true; HideTimer.drawing = nil; if let t = Gallery.all.first(where: { $0.name == "Hava ekranı" })?.template { Model.shared.d.template = t }; StripAlert.enabled = [.pil, .ilac, .cevapsiz, .yagmur]; StripAlert.medicine = [540, 1260] }()
                    StripEditor(m: Model.shared, low: CommandLine.arguments[i + 1] == "serit2")
                } else if CommandLine.arguments[i + 1] == "gunler" {
                    let _ = { UserDefaults.standard.set(true, forKey: "planOn"); DayPlan.faces = [DayPlan.work: 510, DayPlan.rest: 515] }()
                    SmartView(m: Model.shared, only: .faces)
                } else if CommandLine.arguments[i + 1] == "egilim" {
                    let _ = TrendView.sample()
                    TrendView()
                } else if CommandLine.arguments[i + 1] == "gelen" {
                    FacePackSheet(m: Model.shared, pack: FacePack.make(Model.shared))
                } else if CommandLine.arguments[i + 1] == "tasarruf" {
                    let _ = UserDefaults.standard.set(true, forKey: "saveOn")
                    Form { WatchSaverRows(acc: ContentView.violet) }
                } else if CommandLine.arguments[i + 1] == "galbilgi", let f = Gallery.all.first(where: { $0.name == "Hava çemberi" }) {
                    FaceInfoSheet(face: f, features: FaceFeature.of(f.template, Renderer.layout({ var d = Design(); d.template = f.template; return d }(), photo: nil)), choose: { _ in })
                } else if CommandLine.arguments[i + 1].hasPrefix("galeri") {
                    GalleryView(design: Model.shared.d, choose: { _ in })
                } else if CommandLine.arguments[i + 1] == "olcum" {
                    let _ = LightUse.sample()
                    let _ = MeasureUse.sample()
                    ScrollView { MeasureUseCard().padding(18) }.background(Color.uiPage.ignoresSafeArea())
                } else if CommandLine.arguments[i + 1] == "egri" {
                    let _ = LightUse.sample()
                    ScrollView { BatteryCurveCard(samples: BatteryLog.all(), level: 54).padding(18) }.background(Color.uiPage.ignoresSafeArea())
                } else if CommandLine.arguments[i + 1] == "pil" {
                    let _ = LightUse.sample()
                    BatteryView(m: Model.shared)
                } else if CommandLine.arguments[i + 1] == "sporlar" {
                    NavigationView { SportFinderPage() }.navigationViewStyle(.stack)
                } else if CommandLine.arguments[i + 1].hasPrefix("ozet") {
                    let _ = MoveView.sample(40)
                    SummaryView(span: Int(CommandLine.arguments[i + 1].dropFirst(4)) ?? 0)
                } else if CommandLine.arguments[i + 1] == "uyku" {
                    SleepDetailView()
                } else if CommandLine.arguments[i + 1] .hasPrefix("nabiz") {
                    MeasureView(kind: .heart, span: Int(CommandLine.arguments[i + 1].dropFirst(5)) ?? 0)
                } else if CommandLine.arguments[i + 1] == "spo2" {
                    MeasureView(kind: .oxygen)
                } else if CommandLine.arguments[i + 1] == "stres" {
                    MeasureView(kind: .stress)
                } else if CommandLine.arguments[i + 1] == "rehber" {
                    HelpPage { _ in }
                } else if CommandLine.arguments[i + 1] == "sinyal" {
                    NavigationView { WatchSignalsPage() }.navigationViewStyle(.stack).onAppear { WatchSignals.sample() }
                } else if CommandLine.arguments[i + 1] == "sayacekle" {
                    TimerEdit(t: MyTimer(id: "cay", name: "Yumurta", minutes: 7, icon: 4, color: 0))
                } else if let p = ExtraPage(rawValue: CommandLine.arguments[i + 1]) {
                    ExtraPageView(page: p, m: Model.shared)
                } else if SettingsShot.has(CommandLine.arguments[i + 1]) {
                    SettingsShot(name: CommandLine.arguments[i + 1])
                } else {
                    SmartView(m: Model.shared, only: SmartView.Page(rawValue: CommandLine.arguments[i + 1]))
                }
            } else { ContentView() }
        }
    }
}

/// Uygulama kapalıyken iPhone'un izin verdiği zamanlarda saati ve hava durumunu günceller.
/// Ne zaman çalışacağına iOS karar verir (genelde günde birkaç kez); uygulama uygulama değiştiriciden kapatılırsa çalışmaz.
final class BackgroundSync {
    static let shared = BackgroundSync()
    static let id = "com.alikiyak.kadranatolyesi.yenile"
    private let up = Uploader()
    private let wx = WeatherFetcher()

    func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: BackgroundSync.id, using: nil) { task in
            self.schedule()
            self.run(task as! BGAppRefreshTask)
        }
        schedule()
    }

    func schedule() {
        let r = BGAppRefreshTaskRequest(identifier: BackgroundSync.id)
        r.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        try? BGTaskScheduler.shared.submit(r)
    }

    private func run(_ task: BGAppRefreshTask) {
        let d = UserDefaults.standard
        guard d.bool(forKey: "auto"), let s = d.string(forKey: "dev"), let id = UUID(uuidString: s) else {
            task.setTaskCompleted(success: true); return
        }
        // "Arka planda canlı tut" açıksa gönderimi o yapar (kadranla birlikte, "Hava güncellendi" saati de yenilenir);
        // burada yalnız havayı göndermek kadrandaki saati eski bırakıp 30 dakikalık sırayı bozuyordu
        if KeepAwake.on {
            DispatchQueue.main.async { Model.shared.autoSync() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 25) { task.setTaskCompleted(success: true) }
            return
        }
        var finished = false
        let end: (Bool) -> Void = { ok in
            DispatchQueue.main.async {
                if finished { return }
                finished = true
                if ok { d.set(Date(), forKey: "lastBg"); d.set(Date(), forKey: "lastSync") }
                task.setTaskCompleted(success: ok)
            }
        }
        task.expirationHandler = { end(false) }
        DispatchQueue.main.async {
            self.wx.fetchSaved { r, _ in
                guard let r = r else { end(false); return }
                self.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing(r.payload)) { ok, _ in end(ok) }
            }
        }
    }
}

final class Model: ObservableObject {
    @Published var d: Design { didSet { save(); render() } }
    @Published var preview: UIImage?
    @Published var battery: Int? = BatteryLog.all().last?.v
    var batteryTimer: Timer?
    var groupRects: [(String, String, CGRect)] = []
    @Published var allGroups: [(String, String)] = []
    @Published var itemCount = 0
    @Published var dropped: [String] = []
    @Published var photo: UIImage? = Model.loadPhoto() {
        didSet {
            if let p = photo, let data = p.jpegData(compressionQuality: 0.9) { try? data.write(to: Model.photoURL) }
            render()
        }
    }
    static var photoURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("arka-plan.jpg") }
    static func loadPhoto() -> UIImage? { UIImage(contentsOfFile: photoURL.path) }
    @Published var devices: [Uploader.Found] = []
    @Published var deviceId: UUID?
    @Published var deviceName = ""
    @Published var status = "Göndermeden önce KIE OS uygulamasını kapat (uygulama değiştiricide yukarı kaydır)."
    @Published var statusColor = Color.tone(0.6)
    @Published var progress = 0.0
    @Published var busy = false { didSet { if busy && !oldValue { busySince = Date() } } }
    private var busySince = Date.distantPast
    @Published var kisiler: [Kisi] = {
        if let d = UserDefaults.standard.data(forKey: "kisiler"), let v = try? JSONDecoder().decode([Kisi].self, from: d) { return v }
        return []
    }() { didSet { if let d = try? JSONEncoder().encode(kisiler) { UserDefaults.standard.set(d, forKey: "kisiler") } } }
    private var lastAuto = Date.distantPast
    @Published var aod = UserDefaults.standard.bool(forKey: "aod")
    @Published var lastSync = UserDefaults.standard.object(forKey: "lastSync") as? Date
    let follow = MapFollow()
    @Published var followMap = UserDefaults.standard.bool(forKey: "followMap") {
        didSet { UserDefaults.standard.set(followMap, forKey: "followMap"); (followMap || followCity) ? follow.start() : follow.stop() }
    }
    /// Konum (semt) değişince uygulama açılmadan kadranı ve havayı yenile
    @Published var followCity = UserDefaults.standard.bool(forKey: "followCity") {
        didSet { UserDefaults.standard.set(followCity, forKey: "followCity"); (followMap || followCity) ? follow.start() : follow.stop() }
    }
    @Published var auto = UserDefaults.standard.bool(forKey: "auto") { didSet { UserDefaults.standard.set(auto, forKey: "auto") } }

    let up = Uploader()
    let wx = WeatherFetcher()

    init() {
        var v0 = Design()
        if let data = UserDefaults.standard.data(forKey: "design"), let v = try? JSONDecoder().decode(Design.self, from: data) { v0 = v }
        // bir kerelik: "Hava güncellendi" yazısının eski elle kaydırmasını sıfırla (artık kadrana özel küçük satırda)
        if !UserDefaults.standard.bool(forKey: "wxTimeReset1") {
            v0.clockOffsets = v0.clockOffsets?.filter { !$0.key.hasSuffix(":havasaat") }
            UserDefaults.standard.set(true, forKey: "wxTimeReset1")
            if let data = try? JSONEncoder().encode(v0) { UserDefaults.standard.set(data, forKey: "design") }
        }
        // bir kerelik: Boş tuvalin yerleşimi yenilendi, eski kaydırmalar öğeleri üst üste bindiriyordu. Eklenen yazı ve şekillerin yeri kalır
        if !UserDefaults.standard.bool(forKey: "canvasFix1"), let t = Gallery.all.first(where: { $0.name == "Boş tuval" })?.template {
            v0.clockOffsets = v0.clockOffsets?.filter { $0.key != String(t) && (!$0.key.hasPrefix("\(t):") || $0.key.hasPrefix("\(t):L")) }
            if v0.template == t { v0.font = 6; if v0.size < 150 { v0.size = 170 } }
            UserDefaults.standard.set(true, forKey: "canvasFix1")
            if let data = try? JSONEncoder().encode(v0) { UserDefaults.standard.set(data, forKey: "design") }
        }
        d = v0
        if let s = UserDefaults.standard.string(forKey: "dev"), let u = UUID(uuidString: s) {
            deviceId = u
            deviceName = UserDefaults.standard.string(forKey: "devName") ?? "Saat"
        }
        up.onFound = { [weak self] list in self?.devices = list }
        up.onLog = { [weak self] s in self?.status = s }
        up.onProgress = { [weak self] p in self?.progress = Double(p) / 100 }
        // kalıcı bağlantı: saatte bağlantı simgesi dolu kalır; bağlantı her kurulduğunda (arka planda da) eskiyse güncelle
        up.onLinked = { [weak self] in self?.linked() }
        up.onLinkUp = { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kopma"]) }
        up.onBattery = { [weak self] v in BatteryLog.add(v); ChargeClock.seen(v); self?.battery = v; self?.shareBattery(v); self?.watchBatteryCheck(v); self?.watchChargeCheck(v); self?.watchHealthCheck(); BatteryForecast.check(); PcSaat.shared.changed(); StripAlert.tick() }
        up.onHealth = { [weak self] a, b in HealthLog.merge(a, b); self?.objectWillChange.send() }
        // bağlantı koptu uyarısı: 1 dakika içinde geri bağlanmazsa telefona bildirim
        up.onDisconnect = {
            guard Smart.lostOn else { return }
            let n = UNMutableNotificationContent(); n.title = "Saatle bağlantı koptu"; n.body = "Saat ya da telefon geride kalmış olabilir."; n.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "kopma", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)))
        }
        NotificationCenter.default.addObserver(forName: Notification.Name("wxSaved"), object: nil, queue: .main) { _ in Smart.reschedule() }
        NotificationCenter.default.addObserver(forName: UIDevice.batteryLevelDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.smartTick(); self?.telPilCheck() }
        NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.telPilCheck(); self?.newPlacesCheck() }
        MissedCalls.shared.start()
        WayFinder.listen()
        PhoneLeft.shared.watch()
        if d.showTelPil { UIDevice.current.isBatteryMonitoringEnabled = true }
        if Smart.phoneBatOn { UIDevice.current.isBatteryMonitoringEnabled = true }
        // pil geçmişi için 15 dakikada bir sessizce oku
        batteryTimer = Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { [weak self] _ in self?.readBattery(quiet: true); DispatchQueue.main.asyncAfter(deadline: .now() + 20) { self?.smartTick() }; DispatchQueue.main.asyncAfter(deadline: .now() + 45) { self?.healthTick() }; DispatchQueue.main.asyncAfter(deadline: .now() + 70) { self?.dailyTick() } }
        if let id = deviceId { up.keep(id: id) }
        // harita takibi: 300 m'den fazla gidildiyse ve kadran Harita ise yeniden gönder
        defer { KeepAwake.shared.onMove = { [weak self] l in self?.follow.onMove?(l) } }
        follow.onMove = { [weak self] l in
            guard let self = self else { return }
            // konum geçmişi ve Harita Pro yön oku
            RouteLog.add(l)
            if l.speed > 1.5, l.course >= 0 { UserDefaults.standard.set(l.course, forKey: "mapCourse"); UserDefaults.standard.set(Date(), forKey: "mapCourseAt") }
            // semt değiştiyse (uygulama kapalıyken de iOS uyandırır) kadranı yeni konumla gönder
            if self.followCity, !(Gallery.name(self.d.template) ?? "").hasPrefix("Harita") {
                Task {
                    let p = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first
                    UserDefaults.standard.set(Date(), forKey: "lastMove")
                    var name = "", sure = true
                    if let p = p { let f = await SemtFinder.place(p, l); name = f.city; sure = f.sure }
                    let city = name, known = sure
                    await MainActor.run {
                        let old = UserDefaults.standard.string(forKey: "xCity") ?? ""
                        // semt öğrenilemedi ama ilçe aynı: yazı boşuna ilçeye dönmesin
                        if !known, LiveText.district(old) == city { return }
                        guard !city.isEmpty, city != old, !self.busy, self.deviceId != nil else { return }
                        // "Durunca" seçiliyse: yoldayken her semtte gönderme; araç durunca ya da aynı semtte 3 dk kalınca gönder
                        if UserDefaults.standard.integer(forKey: "cityWhen") == 1 {
                            let ud = UserDefaults.standard
                            if ud.string(forKey: "pendCity") != city {
                                ud.set(city, forKey: "pendCity"); ud.set(Date(), forKey: "pendAt")
                            }
                            ud.set(l.coordinate.latitude, forKey: "pendLat"); ud.set(l.coordinate.longitude, forKey: "pendLon")
                            let stopped = l.speed >= 0 && l.speed < 2   // 7 km/s altı: durdu ya da yürüyor
                            guard stopped else { return }
                            Model.keepLog("Durdun (\(city)): güncelleniyor · arka plan")
                            ud.set("", forKey: "pendCity")
                        }
                        UserDefaults.standard.set(l.coordinate.latitude, forKey: "lat"); UserDefaults.standard.set(l.coordinate.longitude, forKey: "lon")
                        // arka planda gönderim bitsin diye iOS'tan ek süre iste
                        var bt = UIBackgroundTaskIdentifier.invalid
                        bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt) }
                        self.cityPush(city)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 28) { if bt != .invalid { UIApplication.shared.endBackgroundTask(bt) } }
                    }
                }
                return
            }
            guard (Gallery.name(self.d.template) ?? "").hasPrefix("Harita") else { return }
            let ud = UserDefaults.standard
            let last = CLLocation(latitude: ud.double(forKey: "mapLat"), longitude: ud.double(forKey: "mapLon"))
            guard ud.object(forKey: "mapLat") == nil || l.distance(from: last) > 300, !self.busy else { return }
            ud.set(l.coordinate.latitude, forKey: "lat"); ud.set(l.coordinate.longitude, forKey: "lon")
            self.send()
        }
        if followMap || followCity { follow.start() }
        render()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { Coach.resume(); WorkoutTracker.shared.resume() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { Nearby.refresh() }
    }

    /// Kadrana çizilen gökyüzünün kimliği: hava grubu + gece/gündüz
    static func skyKey() -> String {
        let d = UserDefaults.standard
        let c = d.integer(forKey: "cCode")
        let g: Int
        switch c { case 0: g = 0; case 1, 2: g = 1; case 3: g = 3; case 45, 48: g = 45; case 51...67, 80...82: g = 61; case 71...77, 85, 86: g = 71; default: g = 95 }
        // Gökyüzü hava 4: gökyüzü hava paketiyle değişir, kadranın yeniden yüklenmesi (ve bildirimi) gerekmez
        if let data = d.data(forKey: "design"), let des = try? JSONDecoder().decode(Design.self, from: data),
           ([LiveSky.faceName] + PackFace.arcs).contains(Gallery.name(des.template) ?? "") { return "canli" }
        // Modüler tahmin: 2 saatte bir bakılır (güneş yolu: FaceSame.sunTick)
        if let data = d.data(forKey: "design"), let des = try? JSONDecoder().decode(Design.self, from: data),
           Gallery.name(des.template) == "Modüler tahmin" {
            return "\(g)-\(WeatherFetcher.dayNow)-s\(Calendar.current.component(.hour, from: Date()) / 2)"
        }
        // Hava ekranı: akşam gökyüzü alacakaranlıkta değişir. Saatlik tahmin 3 saatte bir yenilenir (SkyAuto.hoursOld)
        if let data = d.data(forKey: "design"), let des = try? JSONDecoder().decode(Design.self, from: data),
           ["Hava ekranı", "Liquid Glass gökyüzü 3", "Liquid Glass sade gökyüzü", "Liquid Glass hava dev simge"].contains(Gallery.name(des.template) ?? "") {
            return "\(g)-\(WeatherFetcher.dayNow)-t\(WeatherFetcher.twilightNow)"
        }
        // Sade gökyüzü: tahmin yok; yalnız hava grubu, gece/gündüz ve alacakaranlık değişince yenilenir
        if let data = d.data(forKey: "design"), let des = try? JSONDecoder().decode(Design.self, from: data),
           Gallery.name(des.template) == "Sade gökyüzü" {
            return "\(g)-\(WeatherFetcher.dayNow)-t\(WeatherFetcher.twilightNow)"
        }
        // Gökyüzü hava: açık gündüzde güneşli ↔ açık geçişinde de kadran yenilensin
        // ve alacakaranlığa girip çıkınca
        if let data = d.data(forKey: "design"), let des = try? JSONDecoder().decode(Design.self, from: data),
           (Gallery.name(des.template) ?? "").hasPrefix("Gökyüzü hava") || Gallery.name(des.template) == "Liquid Glass hava ekranı" {
            return "\(g)-\(WeatherFetcher.dayNow)-g\(g == 0 && WeatherFetcher.sunnyNow)-t\(WeatherFetcher.twilightNow)"
        }
        return "\(g)-\(WeatherFetcher.dayNow)"
    }

    func save() {
        if let data = try? JSONEncoder().encode(d) { UserDefaults.standard.set(data, forKey: "design") }
    }

    func render() {
        let s = d, ph = photo
        if (Gallery.name(s.template) ?? "").hasPrefix("Meşhur yer") {
            Task { if await Landmark.refreshIfNeeded() { await MainActor.run { self.render() } } }
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let L = Renderer.layout(s, photo: ph)
            let img = UIImage(cgImage: Renderer.compose(L).cgImage)
            let gr = Renderer.groups(L).map { ($0.key, $0.name, $0.rect) }
            let n = L.items.count + 1
            let ag = Renderer.lastGroups
            let dr = Renderer.lastDropped
            DispatchQueue.main.async { self.preview = img; self.groupRects = gr; self.itemCount = n; self.allGroups = ag; self.dropped = dr; PcSaat.shared.changed() }
        }
    }

    /// Telefon şarja takıldı / çıkarıldı ya da pil %20'nin altına indi: kadrandaki yüzde beklemeden yenilensin
    /// (facePending: dakikada bir sinyale bakılır, saat yakındaysa kadran gider)
    func telPilCheck() {
        guard d.showTelPil else { return }
        let dev = UIDevice.current
        let charging = dev.batteryState == .charging || dev.batteryState == .full
        let low = dev.batteryLevel >= 0 && dev.batteryLevel <= 0.2
        let key = (charging ? "s" : "d") + (low ? "l" : "n")
        let ud = UserDefaults.standard
        guard let old = ud.string(forKey: "telPilKey") else { ud.set(key, forKey: "telPilKey"); return }
        guard old != key else { return }
        ud.set(key, forKey: "telPilKey")
        ud.set(true, forKey: "facePending")
        Model.keepLog("Telefon " + (charging ? "şarja takıldı" : low ? "pili %20'nin altında" : "şarjdan çıkarıldı") + ": kadran yenilenecek")
    }

    /// Öğrenilen yeni semtler kadranda yoksa: telefon şarjdayken ya da gece (02:00–05:59) kadranı bir kez yeniden gönder.
    /// Yükleme ekranı saate bakılmayan bir anda çıkar, o semtlere sonra gidince kadran yüklenmeden semt adı yazar.
    func newPlacesCheck() {
        guard d.showLoc, LiveText.on, deviceId != nil, !HideTimer.wanted(d.template) else { return }   // yüklemesiz sayaçlı kadranda ad sayısı bilerek az
        let ud = UserDefaults.standard
        let onFace = LiveText.onFace.cities
        guard !onFace.isEmpty else { return }
        let fresh = LiveText.names().filter { !onFace.contains($0) }
        guard !fresh.isEmpty else { return }
        UIDevice.current.isBatteryMonitoringEnabled = true
        let st = UIDevice.current.batteryState
        let charging = st == .charging || st == .full
        let h = Calendar.current.component(.hour, from: Date())
        let byCharge = ud.object(forKey: "placesOnCharge") as? Bool ?? true
        let byNight = ud.object(forKey: "placesAtNight") as? Bool ?? true
        let night = (2...5).contains(h)
        guard (byCharge && charging) || (byNight && night) else { return }
        // aynı yeni adlar için tek deneme; başarısız olursa facePending dakikalık kontrolde yeniden dener
        let key = fresh.sorted().joined(separator: "|")
        guard ud.string(forKey: "newPlacesKey") != key, !ud.bool(forKey: "facePending") else { return }
        ud.set(key, forKey: "newPlacesKey")
        ud.set(true, forKey: "facePending")
        Model.keepLog("Yeni semtler kadrana eklenecek (" + (byCharge && charging ? "şarjda" : "gece") + "): " + fresh.prefix(4).joined(separator: " · "))
    }

    /// Cevapsız arama sayısı değişti: önizlemeyi yenile, kadranı hemen göndermeyi dene.
    /// Meşgulse ya da sinyal zayıfsa facePending işaretli kalır, dakikalık kontrolde gönderilir.
    func missedChanged(delay: Double = 5) {
        render()
        if HideTimer.ready { for k in [delay + 1, delay + 6] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { StripAlert.tick() } } }
        // cevapsız sayısı canlıysa kadranı yükleme: küçük paket yeter
        if LiveText.missedOK(d), LiveText.now != LiveText.sent || MissedCalls.count > 0 {
            if LiveText.onFace.missed { DispatchQueue.main.asyncAfter(deadline: .now() + delay) { LiveText.tick() } }
            else if MissedCalls.count > 0 { UserDefaults.standard.set(true, forKey: "facePending") }   // kadran eski: bir kez yüklenip canlıya geçer
        }
        guard FaceLine.key(d) != FaceLine.onFace || UserDefaults.standard.bool(forKey: "facePending"), deviceId != nil else { return }
        UserDefaults.standard.set(true, forKey: "facePending")
        var bt = UIBackgroundTaskIdentifier.invalid
        bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt); bt = .invalid }
        // yeni cevapsızda 5 sn bekle: arama bildirimi saate önce ulaşsın
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self.lastBrokenTry = .distantPast; self.autoSync() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 28) { if bt != .invalid { UIApplication.shared.endBackgroundTask(bt); bt = .invalid } }
    }

    /// Semt değişti: adı (ya da ilçesi) kadranda hazırsa yalnız hava paketi gider (yükleme ekranı çıkmaz), yoksa kadran yüklenir
    /// settled: bu semtte 3 dakika beklendi, kadran için yeniden bekleme
    func cityPush(_ city: String, settled: Bool = false) {
        if LiveText.onFace.sky || SkyAuto.on, UIApplication.shared.applicationState == .background {
            let ready = LiveText.onFace.cities.contains(city)
            Model.keepLog("\(city): " + (ready ? "kadranda hazır, yalnız hava gidiyor" : settled ? "önce hava, sonra kadran gidiyor" : "şimdi hava gidiyor, burada kalırsan kadran bir kez yenilenir"))
            guard settled, !ready else { sendWeather(); return }
            sendWeather { [weak self] in
                let ud = UserDefaults.standard
                ud.set(ud.string(forKey: "xCity") ?? city, forKey: "skyCity")
                ud.set(Date().addingTimeInterval(-180), forKey: "skyCityAt")
                LiveSky.cityTick()
                guard let self = self, ud.bool(forKey: "facePending") else { return }
                self.lastBrokenTry = .distantPast
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.autoSync() }
            }
            return
        }
        // havası kadrana çizili kadranlar (ör. Gerçek hava fotoğrafı) yalnız gökyüzü değiştiyse yeniden yüklenir; semt canlı yazıdır
        let skySame = UserDefaults.standard.string(forKey: "faceSky") == Model.skyKey()
        // semti canlı yazan kadranda ad hazır değilse yükle; semti çizili olan ya da hiç yazmayan kadranda önce hava gider, sonra çizime bakılır
        let live = !LiveText.onFace.cities.isEmpty
        guard !live || LiveText.knows(city) else { send(); return }
        Model.keepLog(!live ? "\(city): hava gönderiliyor, semt kadranda yazıyorsa kadran da yenilenir" : LiveText.onFace.cities.contains(city) ? "\(city) kadranda hazır: yalnız hava gönderiliyor" : "\(city) listede yok, ilçesi yazılacak: yalnız hava gönderiliyor")
        sendWeather { [weak self] in
            Nearby.refresh()
            guard let self = self, !self.busy else { return }
            if self.cityStale, live { self.send() }
            else if self.cityStale || (Gallery.baked(self.d.template) && !skySame) { self.sendIfChanged(place: true) }
        }
    }

    private var liveWaiting = false
    /// Cevapsız sayısını son hava paketiyle gönderir (birkaç yüz bayt, yükleme ekranı çıkmaz)
    func sendLive() {
        guard let id = deviceId, let last = UserDefaults.standard.data(forKey: "lastWx") else { return }
        // başka gönderim sürüyorsa dakikayı bekleme, az sonra yeniden bak
        if busy {
            // zar ve sayıda son atış kaybolmasın: kısa süre sonra aynı gönderim yeniden denenir
            let st = LiveText.onFace, roll = st.dice || st.draw
            if !liveWaiting { liveWaiting = true; DispatchQueue.main.asyncAfter(deadline: .now() + (roll ? 1.5 : 6)) { self.liveWaiting = false; if roll { self.sendLive() } else { LiveText.tick() } } }
            return
        }
        let n = LiveText.now
        busy = true
        let at = UserDefaults.standard.object(forKey: "xAt") as? Date ?? Date()
        up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](last), at: at)) { ok, m in
            self.busy = false
            if ok { LiveText.sent = n }
            Model.keepLog(LiveText.onFace.draw ? (ok ? "Tamam: sayı saate gönderildi" : "Sayı gitmedi: " + m) : LiveText.onFace.dice ? (ok ? "Tamam: zar saate gönderildi" : "Zar gitmedi: " + m) : ok ? "Tamam: Cevapsız (\(n)) gönderildi" : "Cevapsız gitmedi: " + m)
            if ok, LiveText.now != n { LiveText.tick() }
        }
    }

    /// Kadranda yazan semt, son alınan konumdan farklı mı (konum yazısı açıksa)
    var cityStale: Bool {
        guard d.showLoc || LiveText.onFace.sky else { return false }
        // Gökyüzü hava 4: semt adı sabit; arka planda yeni semtte 3 dakika kalınınca kadran bir kez yüklenir (LiveSky.cityTick)
        if LiveText.onFace.sky, UIApplication.shared.applicationState == .background { return false }
        let c = UserDefaults.standard.string(forKey: "xCity") ?? ""
        if !LiveText.onFace.cities.isEmpty { return !c.isEmpty && !LiveText.knows(c) }
        return !c.isEmpty && c != (UserDefaults.standard.string(forKey: "faceCity") ?? "")
    }

    func linked() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kopma"])
        // telefon uzaktayken biten sayaç: bağlantı gelince saatten hemen kalksın (uygulama açılmadan)
        for k in [2.0, 8, 20] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { HideTimer.back() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 25) { self.smartTick() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 50) { self.dailyTick() }
        let age = Date().timeIntervalSince(lastSync ?? .distantPast)
        guard auto, !busy, age > Model.syncGap, !FaceAlert.blocking else { return }
        if d.liveFace { send(); return }
        sendWeather()
    }

    /// Deneme modu: 1 saat boyunca 30 dakika yerine 2 dakikada bir gönderir, sonra kendiliğinden kapanır
    static var testOn: Bool { (UserDefaults.standard.object(forKey: "testUntil") as? Date ?? .distantPast) > Date() }
    static var syncGap: TimeInterval { testOn ? 2 * 60 : 30 * 60 }
    static var retryGap: TimeInterval { testOn ? 60 : 600 }

    /// Arka plan gönderimlerinin son durumunu saklar (Hava panelinde görünür)
    static func keepLog(_ t: String) {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let line = f.string(from: Date()) + " " + t + (UIApplication.shared.applicationState == .background ? " ·arka plan" : "")
        UserDefaults.standard.set(f.string(from: Date()) + " " + t, forKey: "keepLog")
        // son 12 kayıt: tek satır birbirini eziyordu, hangi denemenin neden olmadığı görünmüyordu
        var h = UserDefaults.standard.stringArray(forKey: "keepHist") ?? []
        h.append(line); if h.count > 12 { h.removeFirst(h.count - 12) }
        UserDefaults.standard.set(h, forKey: "keepHist")
        OpLog.add(line.count > 6 ? String(line.dropFirst(6)) : line)
    }

    func noteSync() {
        NewFaceGuard.alive()
        let now = Date()
        UserDefaults.standard.set(now, forKey: "lastSync")
        lastSync = now
    }

    func choose(_ f: Uploader.Found) {
        up.keep(id: f.id)
        deviceId = f.id; deviceName = f.name
        UserDefaults.standard.set(f.id.uuidString, forKey: "dev")
        UserDefaults.standard.set(f.name, forKey: "devName")
    }

    /// Arka planda yalnız hava gittiyse uygulama açılınca kadranı da (ör. "Hava güncellendi" saati) yenile
    /// Gökyüzü fotoğrafı değişmeli ama uygulama arka planda: kullanıcıya dokunarak güncelleme bildirimi gönder (her değişimde bir kez)
    func skyNotice() {
        let ud = UserDefaults.standard
        guard Gallery.baked(d.template), deviceId != nil, UIApplication.shared.applicationState == .background else { return }
        let key = Model.skyKey()
        guard !SkyAuto.on else { return }   // kadran kendisi yenileniyor
        guard ud.string(forKey: "faceSky") != nil, ud.string(forKey: "faceSky") != key, ud.string(forKey: "skyNoticeKey") != key else { return }
        ud.set(key, forKey: "skyNoticeKey")
        FaceSame.check { changed in if changed { Model.skyTap() } else { FaceSame.settle() } }
    }
    private static func skyTap() {
        let n = UNMutableNotificationContent()
        n.title = "Kadranı güncellemek için dokun"
        n.body = WeatherFetcher.twilightNow ? "Alacakaranlık başladı; gökyüzü fotoğrafı değişecek." : "Hava değişti; gökyüzü fotoğrafı yenilenecek."
        n.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "gokyuzu", content: n, trigger: nil))
    }

    /// Gökyüzü hava kadranlarında hava açık/parçalıysa akşam ve sabah alacakaranlığının başına bildirim kur
    func scheduleTwilightNotice() {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: ["alaca-aksam", "alaca-sabah"])
        let ud = UserDefaults.standard
        guard !SkyAuto.on else { return }   // kadran kendisi yenileniyor, dokunmak gerekmez
        guard Gallery.name(d.template) != LiveSky.faceName, (Gallery.name(d.template) ?? "").hasPrefix("Gökyüzü hava") || ["Hava ekranı", "Sade gökyüzü"].contains(Gallery.name(d.template) ?? ""), deviceId != nil, (0...2).contains(ud.integer(forKey: "cCode")) else { return }
        func mins(_ k: String) -> Int? {
            guard let t = (ud.stringArray(forKey: k) ?? []).first else { return nil }
            let p = t.split(separator: ":").compactMap { Int($0) }
            return p.count == 2 ? p[0] * 60 + p[1] : nil
        }
        guard let r = mins("xRise"), let st = mins("xSet") else { return }
        let cal = Calendar.current, now = Date()
        func next(_ m: Int) -> DateComponents {
            var d = cal.date(bySettingHour: m / 60, minute: m % 60, second: 30, of: now)!
            if d <= now { d = cal.date(byAdding: .day, value: 1, to: d)! }
            return cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d)
        }
        for (id, m, body) in [("alaca-aksam", st, "Akşam alacakaranlığı başladı."), ("alaca-sabah", max(r - 60, 0), "Sabah alacakaranlığı başladı.")] {
            let n = UNMutableNotificationContent()
            n.title = "Kadranı güncellemek için dokun"; n.body = body + " Gökyüzü fotoğrafı değişecek."; n.sound = .default
            c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: next(m), repeats: false)))
        }
    }

    func refreshFaceIfStale() {
        let lastFace = UserDefaults.standard.object(forKey: "lastFace") as? Date ?? .distantPast
        guard d.showWxTime, !d.wxStamp, deviceId != nil, Date().timeIntervalSince(lastFace) > Model.syncGap else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { if !self.busy { self.send() } }
    }

    /// Uygulama açıldığında: saati ayarla ve hava durumunu gönder (KIE OS olmadan kullanım için)
    func autoSync() {
        // son 30 dakika içinde güncelleme yapıldıysa (açılışta ya da arka planda) tekrar yapma
        // bir gönderim 4 dakikadan uzun sürdüyse takılmıştır: kilidi aç, sonraki denemeye izin ver
        if busy && Date().timeIntervalSince(busySince) > 240 { busy = false; up.busy = false; Model.keepLog("Önceki iş takıldı, sıfırlandı. Takıldığı yer: " + String(status.prefix(90)))
            // ayrı satırda kalıcı sakla: hemen ardından başlayan yeni gönderim "Son durum"u ezse de görünsün
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            UserDefaults.standard.set(f.string(from: busySince) + " başladı, " + f.string(from: Date()) + " sıfırlandı (" + (UIApplication.shared.applicationState == .background ? "arka planda" : "açıkken") + "). Takıldığı yer: " + String(status.prefix(120)), forKey: "keepStuck") }
        // kadran bekliyorsa (yarıda kaldı → saat hazır kadrana düştü, ya da sinyal zayıf olduğu için gönderilmedi):
        // dakikada bir sinyale bak, güçlüyse gönder (telefon saatin yanına gelince kendiliğinden)
        let ud = UserDefaults.standard
        // pil uyarısı kadranı duruyorsa saate başka bir şey yükleme; süresi dolduysa seçili kadranı geri yükle
        let alerting = FaceAlert.blocking
        if FaceAlert.holding() { return }
        if alerting { lastBrokenTry = .distantPast }
        let restore = FaceAlert.restoring
        newPlacesCheck()
        if ud.bool(forKey: "faceBroken") || ud.bool(forKey: "facePending") || restore, auto || restore, !busy, deviceId != nil, !NewFaceGuard.blocked(d.template), Date().timeIntervalSince(lastBrokenTry) > 60 {
            lastBrokenTry = Date()
            up.rssi { [weak self] v in
                guard let self = self, !self.busy, let id = self.deviceId else { return }
                guard Model.strong(v) else { return }
                Model.keepLog((restore ? "Geçici ekran bitti" : ud.bool(forKey: "faceBroken") ? "Saat hazır kadrana düşmüştü" : "Sinyal güçlendi") + ", kadran gönderiliyor" + (v.map { " (\($0) dBm)" } ?? "") + (UIApplication.shared.applicationState == .background ? " (arka planda)" : ""))
                self.faceInBg = true
                self.sendFace(id: id, file: nil, label: "Kadran gönderiliyor…", weather: nil)
            }
        }
        // önce kadran geri gelsin, hava ondan sonra gider
        if restore, FaceAlert.justReleased { return }
        // "Durunca": yeni semtte 3 dakikadır kalındıysa (araç durunca konum bildirimi gelmez) kadranı şimdi gönder
        if followCity, ud.integer(forKey: "cityWhen") == 1, let pc = ud.string(forKey: "pendCity"), !pc.isEmpty,
           let at = ud.object(forKey: "pendAt") as? Date, Date().timeIntervalSince(at) >= 180, !busy, deviceId != nil {
            ud.set("", forKey: "pendCity")
            if pc != (ud.string(forKey: "xCity") ?? "") {
                ud.set(ud.double(forKey: "pendLat"), forKey: "lat"); ud.set(ud.double(forKey: "pendLon"), forKey: "lon")
                Model.keepLog("3 dk aynı semtte (\(pc)): güncelleniyor" + (UIApplication.shared.applicationState == .background ? " · arka plan" : ""))
                var bt = UIBackgroundTaskIdentifier.invalid
                bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt) }
                cityPush(pc, settled: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 28) { if bt != .invalid { UIApplication.shared.endBackgroundTask(bt) } }
                return
            }
        }
        let since = Date().timeIntervalSince(lastSync ?? .distantPast)
        let due = WxStamp.onFace && !Model.testOn ? WxStamp.due(lastSync) : since > Model.syncGap
        if due {
            let why = !auto ? "otomatik güncelleme kapalı" : busy ? "meşgul (önceki gönderim sürüyor)" : deviceId == nil ? "saat seçili değil" : Date().timeIntervalSince(lastAuto) <= Model.retryGap ? (Model.testOn ? "1 dk içinde denendi, bekliyor" : "10 dk içinde denendi, bekliyor") : nil
            // "10 dk içinde denendi" kaydı az önceki denemenin sonucunu (Tamam / hata) silmesin: o sonuç görünür kalsın
            let prev = UserDefaults.standard.string(forKey: "keepLog") ?? ""
            let quietSkip = why?.contains("dk içinde denendi") == true && !prev.isEmpty && !prev.contains("Atlandı")
            if let w = why, !quietSkip { Model.keepLog("Atlandı: " + w) }
        }
        guard auto, !busy, deviceId != nil, due, Date().timeIntervalSince(lastAuto) > Model.retryGap else { return }
        Model.keepLog("Gönderim başladı" + (UIApplication.shared.applicationState == .background ? " (arka planda)" : ""))
        lastAuto = Date()
        // Hava kadranı ve Canlı bulut: arka plan/tahmin kadrana çizili; 3 saatten eskiyse kadranı da yenile
        let lastFace = UserDefaults.standard.object(forKey: "lastFace") as? Date ?? .distantPast
        // Arka planda kadranın tamamını (yüzlerce KB) göndermek gece boyunca "yazma zaman aşımı" / "0x19 yanıtsız" ile hep yarıda kaldı;
        // arka planda yalnız hava bilgisi gider (birkaç yüz bayt). Kadranın kendisi uygulama açılınca yenilenir.
        if UIApplication.shared.applicationState == .background {
            // önce küçük hava paketi (her zaman gidiyor); "Hava güncellendi" açıksa ardından kadran da gitsin.
            // Kadran yarıda kalırsa hava yine güncel kalır, yazı bir sonraki turda düzelir.
            if d.liveFace || d.showLoc {
                sendWeather { [weak self] in
                    guard let self = self else { return }
                    // yalnız konum açıksa: semt değişmediyse kadranı boşuna gönderme
                    guard self.d.liveFace || self.cityStale else { return }
                    let go: () -> Void = {
                        self.up.rssi { v in
                            guard !self.busy, let id = self.deviceId else { return }
                            guard Model.strong(v) else {
                                // zayıf sinyalde kadran yarıda kalıp saati hazır kadrana düşürüyordu: şimdilik yalnız hava, kadran yaklaşınca
                                UserDefaults.standard.set(true, forKey: "facePending")
                                Model.keepLog("Sinyal zayıf (\(v.map { "\($0) dBm" } ?? "?")): yalnız hava gitti, kadran telefon yaklaşınca · arka plan")
                                return
                            }
                            self.faceInBg = true
                            self.sendFace(id: id, file: nil, label: "Kadran (Hava güncellendi saati)", weather: nil)
                        }
                    }
                    // semti çizili olan ya da hiç yazmayan kadran: çizimi değişmediyse yükleme
                    guard !self.d.liveFace, LiveText.onFace.cities.isEmpty else { go(); return }
                    FaceSame.check(place: true) { changed in if changed { go() } else { FaceSame.settle() } }
                }
            } else { sendWeather() }
            return
        }
        let drawnCity = LiveText.onFace.cities.isEmpty
        if d.liveFace || (cityStale && !drawnCity) { send(); return }
        if (d.showCounter || d.showFx || d.showPrayer || d.showShift) && Date().timeIntervalSince(lastFace) > (d.showPrayer ? 3600 : 3 * 3600) { send(); return }
        // zemini ya da semti çizili kadran: önce hava gider, çizim değiştiyse kadran da gider
        if cityStale || (Gallery.baked(d.template) && Date().timeIntervalSince(lastFace) > 3 * 3600) { sendWeather { self.sendIfChanged(place: true) }; return }
        sendWeather()
    }

    /// Zamanlayıcı: süre dolunca iPhone bildirimi (saat bildirimleri alıyorsa saate de düşer)
    @Published var timerEnd: Date? = {
        let t = UserDefaults.standard.double(forKey: "timerEnd")
        return t > Date().timeIntervalSince1970 ? Date(timeIntervalSince1970: t) : nil
    }()

    func startTimer(minutes: Int) {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async {
                guard ok else { self.status = "Zamanlayıcı için bildirim izni gerekli: Ayarlar › Kadran Atölyesi › Bildirimler."; return }
                let content = UNMutableNotificationContent()
                content.title = "Zamanlayıcı"
                content.body = "\(minutes) dakika doldu."
                content.sound = .default
                c.removePendingNotificationRequests(withIdentifiers: ["zamanlayici"])
                c.add(UNNotificationRequest(identifier: "zamanlayici", content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(minutes * 60), repeats: false)))
                let end = Date().addingTimeInterval(TimeInterval(minutes * 60))
                self.timerEnd = end
                UserDefaults.standard.set(end.timeIntervalSince1970, forKey: "timerEnd")
                DispatchQueue.main.asyncAfter(deadline: .now() + TimeInterval(minutes * 60)) {
                    if let e = self.timerEnd, e <= Date().addingTimeInterval(1) {
                        self.timerEnd = nil
                        Task { @MainActor in _ = await self.sendIconNotice(.takvim, "Süre doldu", "\(minutes) dakikalık sayaç bitti.") }
                    }
                }
            }
        }
    }

    /// Saate doğrudan mesaj gönder (KIE OS'un bildirim komutu 0x79)
    func sendNotice(_ title: String, _ body: String, quiet: Bool = false) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        if quiet, SleepMode.silent("\(title) mesajı") { return }
        if !quiet { busy = true; statusColor = Color.tone(0.6); status = "Mesaj gönderiliyor…" }
        up.upload(id: id, file: nil, faceId: 0, notice: (title, body)) { ok, m in
            if !quiet { self.busy = false }
            self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    /// Ayar bulucu: saatin ayarlarını oku, öncekiyle karşılaştır
    @Published var probe: [(String, String)] = []
    @Published var probePrev: [String: String] = [:]
    func probeSettings(wide: Bool = false) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        probePrev = Dictionary(probe.map { ($0.0, $0.1) }, uniquingKeysWith: { a, _ in a })
        up.probeOn = true; up.probeWide = wide
        busy = true; statusColor = Color.tone(0.6); status = "Saatin ayarları okunuyor… (yaklaşık \(wide ? 2 : 1) dakika)"
        up.upload(id: id, file: nil, faceId: 0) { ok, m in
            self.up.probeOn = false; self.up.probeWide = false
            self.busy = false
            self.probe = self.up.probeOut
            self.status = ok ? "Ayarlar okundu: \(self.probe.count) değer." : m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    @Published var liveOn = UserDefaults.standard.bool(forKey: "batLive")
    func setLive(_ on: Bool) {
        liveOn = on; UserDefaults.standard.set(on, forKey: "batLive")
        if on {
            if let v = battery { shareBattery(v) } else { readBattery(quiet: true) }
        } else {
            Task { for a in Activity<WatchBatteryAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) } }
        }
    }
    func shareBattery(_ v: Int) {
        guard liveOn, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let st = WatchBatteryAttributes.ContentState(level: v, at: Date(), charging: false)
        let content = ActivityContent(state: st, staleDate: Date().addingTimeInterval(8 * 3600))
        if let a = Activity<WatchBatteryAttributes>.activities.first {
            Task { await a.update(content) }
        } else if UIApplication.shared.applicationState == .active {
            _ = try? Activity.request(attributes: WatchBatteryAttributes(name: deviceName.isEmpty ? "Saat" : deviceName.replacingOccurrences(of: " (bağlı)", with: "")), content: content)
        }
    }

    /// Saatin uygulama bildirim izinlerini gönder (0x05). mask nil: hepsi açık
    func enableNotifications(mask: [UInt8]? = nil) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        up.notifyMask = mask
        busy = true; statusColor = Color.tone(0.6); status = "Bildirim izinleri gönderiliyor…"
        up.upload(id: id, file: nil, faceId: 0, notifyAll: true) { ok, m in
            self.busy = false
            self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    func cancelTimer() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["zamanlayici"])
        timerEnd = nil
        UserDefaults.standard.removeObject(forKey: "timerEnd")
    }

    /// Saatin pil yüzdesini oku (saat de eşitlenir)
    func readBattery(quiet: Bool = false) {
        guard let id = deviceId, !busy, !up.busy else { return }
        if !quiet { busy = true }
        // yanında parlaklığı da sorar: saatin menüsünden değiştirilse de "Parlaklığa göre pil" bilsin
        up.asks = [(0x07, 0x70, [0])]; up.answers = [:]
        up.upload(id: id, file: nil, faceId: 0, weather: nil) { ok, _ in
            self.up.asks = []
            if ok, let n = self.up.answers[0x07]?.first { LightUse.seen(Int(n)) }
            if !quiet { self.busy = false }
        }
    }

    func syncTime() {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        busy = true; statusColor = Color.tone(0.6); status = "Saat ayarlanıyor…"
        up.upload(id: id, file: nil, faceId: 0, weather: nil) { ok, m in
            self.busy = false
            self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    /// Hazır bir hava paketini olduğu gibi gönderir (deneme için)
    func sendWeatherBytes(_ b: [UInt8], label: String) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        busy = true; statusColor = Color.tone(0.6); status = label
        up.upload(id: id, file: nil, faceId: 0, weather: b) { ok, m in
            self.busy = false
            self.status = label + "\n" + m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    /// Yarıda kalan gönderimi 2 dakika sonra bir kez daha dene; üst üste hatada 30 dakikayı bekle (gece boyu 3 dakikada bir deneyip saati yormasın)
    private var lastRetry = Date.distantPast
    /// arka planda havadan sonra giden kadran: yarıda kalırsa tekrar denemeyi tetiklemesin (hava zaten gitti)
    var faceInBg = false
    /// kadran gönderimi için yeterli sinyal: -80 dBm ve üstü (aynı odada genelde -50…-70); okunamazsa dene
    static func strong(_ v: Int?) -> Bool { guard let v = v else { return true }; return v >= -80 }
    private var lastBrokenTry = Date.distantPast
    func retrySoon() {
        if faceInBg { faceInBg = false; return }
        guard Date().timeIntervalSince(lastRetry) > 20 * 60 else { return }
        lastRetry = Date()
        lastAuto = Date().addingTimeInterval(-Model.retryGap + 120)
    }

    func sendWeather(then: (() -> Void)? = nil) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        busy = true; progress = 0; statusColor = Color.tone(0.6)
        status = "Hava durumu alınıyor…"
        wx.fetch { r, err in
            guard let r = r else {
                self.busy = false
                self.status = "Hava durumu alınamadı: \(err ?? "")"
                self.statusColor = Color.badText
                return
            }
            self.status = r.summary
            self.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing(r.payload)) { ok, m in
                self.busy = false
                Model.keepLog((ok ? "Tamam: " : "") + m)
                if !ok { self.retrySoon() }
                if ok { self.noteSync() }
                if ok, let t = then { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { t() } }
                self.status = r.summary + "\n" + m
                self.statusColor = ok ? Color.okText : Color.badText
                // arka planı havaya göre çizilen kadranlarda hava değiştiyse (bulut → yağmur, gündüz → gece) kadranı da yenile
                let ud = UserDefaults.standard
                if ok && Gallery.baked(self.d.template) && UIApplication.shared.applicationState != .background,
                   ud.string(forKey: "faceSky") != Model.skyKey() || SkyAuto.hoursOld {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.sendIfChanged() }
                }
                // arka plandaysa fotoğraflı kadran gönderilemez: değişmesi gerekiyorsa "dokun" bildirimi, alacakaranlık için zamanlı bildirim
                self.skyNotice()
                self.scheduleTwilightNotice()
            }
        }
    }

    func addContacts(_ list: [Kisi]) {
        var all = kisiler
        for k in list where !all.contains(k) { all.append(k) }
        if all.count > Kisi.max { status = "Saate en fazla \(Kisi.max) kişi gönderilebilir; fazlası eklenmedi." }
        kisiler = Array(all.prefix(Kisi.max))
    }

    func sendLinkProbe() {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        let ud = UserDefaults.standard
        let b = ud.integer(forKey: "linkBatch2") % 2
        ud.set(b, forKey: "linkBatch2")
        var t = d; t.template = 97
        let data = Renderer.buildFile(t, photo: nil)
        ud.set((b + 1) % 2, forKey: "linkBatch2")
        sendFace(id: id, file: data, label: "Bağlantı testi liste \(b + 1)/2 gönderildi.", weather: nil)
    }

    @Published var aodKind = max(2, UserDefaults.standard.integer(forKey: "aodKind"))

    /// Deneme: kadran dosyasındaki tür işaretini değiştirerek daima açık ekran kadranı olarak tanınıyor mu bak
    func sendAODTest() {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        let k = aodKind
        var t = d; t.template = 98
        let data = Renderer.buildFile(t, photo: nil, kind: k)
        sendFace(id: id, file: data, label: "Daima açık ekran denemesi (tür \(k))", weather: nil)
        aodKind = k >= 4 ? 2 : k + 1
        UserDefaults.standard.set(aodKind, forKey: "aodKind")
    }

    func setAOD(_ on: Bool) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        aod = on; UserDefaults.standard.set(on, forKey: "aod")
        ChargeClock.manual(on)
        busy = true; statusColor = Color.tone(0.6); status = on ? "Daima açık ekran açılıyor…" : "Daima açık ekran kapatılıyor…"
        up.upload(id: id, file: nil, faceId: 0, weather: nil, aod: on) { ok, m in
            self.busy = false
            self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    func sendContacts() {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        busy = true; progress = 0; statusColor = Color.tone(0.6); status = "Rehber gönderiliyor…"
        up.upload(id: id, file: nil, faceId: 0, weather: nil, contacts: Kisi.packets(kisiler)) { ok, m in
            self.busy = false
            self.status = ok ? "\(self.kisiler.count) kişi saate gönderildi." : m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    func send(file: Data? = nil, label: String = "") {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        if file == nil && d.showPrayer && Prayer.times(Date()) == nil && UserDefaults.standard.object(forKey: "prTry") as? Date ?? .distantPast < Date().addingTimeInterval(-600) {
            UserDefaults.standard.set(Date(), forKey: "prTry")
            busy = true; status = "Namaz vakitleri alınıyor…"
            Prayer.fetch { self.busy = false; self.render(); self.send(label: label) }
            return
        }
        if file == nil && d.showFx && FX.stale {
            busy = true; status = "Kurlar alınıyor…"
            FX.fetch { self.busy = false; self.render(); self.send(label: label) }
            return
        }
        if file == nil && (Gallery.needsWeather(d.template) || d.showWeather || d.showWxTime || d.wxShort || d.showLoc || d.showRain) {
            // hava durumu kadranı: önce havayı al, kadranla birlikte gönder
            busy = true
            status = "Hava durumu alınıyor…"
            var answered = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 90) {
                if !answered { answered = true; self.busy = false; Model.keepLog("Hava alınamadı (konum ya da internet yanıt vermedi)") }
            }
            wx.fetch { r, e in
                if answered { return }
                answered = true
                if r == nil { Model.keepLog("Hava alınamadı: " + (e ?? "bilinmeyen")) }
                if (Gallery.name(self.d.template) ?? "").hasPrefix("Harita") {
                    self.status = "Harita hazırlanıyor…"
                    MapSnap.fetch { _ in self.sendFace(id: id, file: nil, label: label, weather: r?.payload) }
                } else { self.sendFace(id: id, file: nil, label: label, weather: r?.payload) }
            }
            return
        }
        sendFace(id: id, file: file, label: label, weather: nil)
    }

    /// Veri türü testi kadranını hava durumuyla birlikte gönderir
    func sendProbe() {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        var t = d; t.template = 99
        let data = Renderer.buildFile(t, photo: nil)
        sendFace(id: id, file: data, label: "Veri testi. Test değerleri: sıcaklık 21, en düşük -9, en yüksek 12, nem 77, hissedilen -7, UV 5, rüzgâr 6",
                 weather: WeatherFetcher.probePayload())
    }

    private func sendFace(id: UUID, file: Data?, label: String, weather: [UInt8]?) {
        // Pomodoro ya da koşu ekranı saatte: seçili kadran ancak o bitince gider
        if Coach.active || WatchSport.active {
            busy = false
            UserDefaults.standard.set(true, forKey: "facePending")
            status = WatchSport.active ? "Saatte egzersiz sürüyor. Bitince kadranın kendiliğinden gider." : "Saatte Pomodoro, koşu ya da sayaç ekranı duruyor. Bitince kadranın kendiliğinden gider; hemen istersen Araçlar'dan durdur."
            statusColor = Color.badText
            return
        }
        // arabanın yönü saatte: seçili kadran o bitince gider
        if WayFinder.temp {
            busy = false
            UserDefaults.standard.set(true, forKey: "facePending")
            status = "Saatte arabanın yönü duruyor. Bitince kadranın kendiliğinden gelir; hemen istersen Yön bul'dan durdur."
            statusColor = Color.badText
            return
        }
        busy = true; progress = 0; statusColor = Color.tone(0.6)
        status = label.isEmpty ? "Kadran hazırlanıyor…" : label
        let s = d, ph = photo
        // canlı cevapsıza yer var mı: her gönderimde yeniden bakılır (eski işaret kalırsa cevapsız hep yükleme ile geliyordu)
        UserDefaults.standard.removeObject(forKey: "missedNoRoom")
        if file == nil, LiveText.missedOK(s), !LiveText.state(Renderer.layout(s, photo: ph)).missed {
            UserDefaults.standard.set(s.template, forKey: "missedNoRoom")
            Model.keepLog("Bu kadranda canlı cevapsıza yer yok: cevapsız yükleme ile gelir")
        }
        let line = FaceLine.key(d), skyLook = SkyAuto.key(d.template)
        // güncelleme saati bu andan başlar (hava alınmadıysa son havanın saatinden)
        let wxStart: Date = weather != nil ? Date() : (UserDefaults.standard.object(forKey: "xAt") as? Date ?? Date())
        WxStamp.building = wxStart
        LiveText.visit(UserDefaults.standard.string(forKey: "xCity") ?? "")
        LiveText.building = LiveText.names()
        let sun = FaceSame.clock
        let carNow = CarSnap.take()
        let liveN = MissedCalls.count, noHours = !WeatherFetcher.hoursReady, cells = Glass.cellsNow
        DispatchQueue.global(qos: .userInitiated).async {
            // Meşhur yer kadranı: ilçe değiştiyse önce yeni yerin fotoğrafını getir
            if file == nil && (Gallery.name(s.template) ?? "").hasPrefix("Meşhur yer") {
                let sem = DispatchSemaphore(value: 0)
                Task { _ = await Landmark.refreshIfNeeded(); sem.signal() }
                _ = sem.wait(timeout: .now() + 30)
            }
            // kadrana çizilen meşhur yer (boş: fotoğraf henüz bulunamadı)
            let lm: String? = file == nil && (Gallery.name(s.template) ?? "").hasPrefix("Meşhur yer") ? Landmark.title : nil
            FaceSame.sunMin = sun; FaceSame.drawnCar = carNow
            let data = file ?? Renderer.buildFile(s, photo: ph)
            let L0: Renderer.Layout? = file == nil ? Renderer.layout(s, photo: ph) : nil
            FaceSame.sunMin = nil; FaceSame.drawnCar = nil
            let mark = L0.map { FaceSame.mark($0) }
            let shot: UIImage? = L0.map { UIImage(cgImage: Renderer.compose($0).cgImage) }
            let stamped = L0.map { WxStamp.isStamped($0) } ?? false
            let live = L0.map { LiveText.state($0) } ?? LiveText.State()
            HideTimer.slim = 0   // küçültme yalnız bu gönderim içindi
            let wxSlot = WxStamp.nowSlot
            self.up.upload(id: id, file: data, faceId: FaceBuilder.crc16(data), weather: file == nil ? WxStamp.withFace(weather, stamped: stamped, start: wxStart, live: live) : weather) { ok, m in
                self.busy = false
                if file == nil, Renderer.lastDropped.contains("Yüklemesiz sayaç") { Model.keepLog("Yüklemesiz sayaç konmadı: fazla öğe \(HideTimer.extra), \(Renderer.lastSqueeze). En çok yer: \(Renderer.lastBreakdown)") }
                Model.keepLog((ok ? "Tamam: " : "") + m + (file == nil ? " [\(data.count / 1024) KB\(Renderer.lastSqueeze.isEmpty ? "" : ", " + Renderer.lastSqueeze)]" : "") + (weather == nil && !self.faceInBg ? " (hava alınamadı)" : ""))
                // yarıda kaldıysa (saat "Yükseltme başarısız" der, eski kadranda kalır) 2 dakika sonra yeniden dene
                if file == nil { NewFaceGuard.result(s.template, ok) }
                if !ok { self.retrySoon() } else { self.faceInBg = false }
                // yarıda kalan kadran gönderiminde saat kendi hazır kadranına (renkli şeritler) düşüyor: işaretle, en kısa sürede yeniden gönder
                // Gökyüzü hava 4: saate hiç ulaşılamadıysa (telefon uzaktaydı) saatteki kadran sağlamdır, dönünce boşuna yüklenmesin
                let wasBroken = UserDefaults.standard.bool(forKey: "faceBroken")
                UserDefaults.standard.set(ok ? false : LiveText.onFace.sky || SkyAuto.on ? (wasBroken || self.progress > 0) : true, forKey: "faceBroken")
                // gönderim sürerken yeni cevapsız geldiyse kadran bir kez daha gitsin
                WxStamp.building = nil
                LiveText.building = nil
                if ok, file == nil { FaceAlert.restored(hidden: live.alert || live.timer); FaceUse.mark(Gallery.name(self.d.template) ?? "Kadran") }
                if ok {
                    LiveText.onFace = live
                    if live.missed { LiveText.sent = liveN }
                    // bu kadranda canlı cevapsıza yer yoksa eski yönteme dön
                    if file == nil, !live.missed, LiveText.missedOK(s) { UserDefaults.standard.set(s.template, forKey: "missedNoRoom") }
                }
                if ok { PcSaat.face(shot) }
                if file == nil { PcSaat.done(ok, Gallery.name(s.template) ?? "") }
                if ok { FaceSame.saved(mark, sun: sun); if file == nil { NewFaceTick.sent(); CarSnap.onFace = carNow } }
                if ok { WxStamp.onFace = stamped; WxStamp.faceStart = stamped ? wxStart : nil; UserDefaults.standard.set(wxSlot, forKey: "faceWxSlot") }
                if ok { FaceLine.onFace = line; UserDefaults.standard.set(lm, forKey: "lmOnFace")
                    // kadran fotoğrafsız gitti ama gönderim sırasında fotoğraf bulunduysa bir kez daha gitsin
                    let lmLate = lm == "" && !Landmark.title.isEmpty
                    UserDefaults.standard.set(FaceLine.key(self.d) != line || lmLate, forKey: "facePending"); UserDefaults.standard.set(UserDefaults.standard.string(forKey: "xCity") ?? "", forKey: "faceCity") }
                if ok, file == nil { UserDefaults.standard.set(s.template, forKey: "faceTpl"); UserDefaults.standard.set(skyLook, forKey: "skyAutoFace") }
                else if ok { UserDefaults.standard.removeObject(forKey: "faceTpl") }
                if ok { UserDefaults.standard.set(noHours, forKey: "faceNoHours"); UserDefaults.standard.set(cells, forKey: "faceCells"); UserDefaults.standard.set(Date(), forKey: "lastFace"); if weather != nil { self.noteSync() }; UserDefaults.standard.set(Model.skyKey(), forKey: "faceSky") }
                if ok {
                    var t: String = m + " (\(data.count / 1024) KB, \(FaceBuilder.lastImageCount) resim)"
                    if Renderer.lastShrink < 0.99 {
                        let pc: Int = Int((1 - Renderer.lastShrink) * 100)
                        t += " Dosya büyük olduğu için halkalar %\(pc) küçültüldü."
                    }
                    if Renderer.lastPhotoReduced > 0 { t += " Saate sığsın diye fotoğraf yumuşatıldı (\(Renderer.lastPhotoReduced). adım). En çok yer: \(Renderer.lastBreakdown)." }
                    if !Renderer.lastDropped.isEmpty { t += " Yer kalmadığı için çıkarıldı: " + Renderer.lastDropped.joined(separator: ", ") + "." }
                    if FaceBuilder.lastImageCount > Renderer.imageLimit { t += " Dikkat: resim sayısı yüksek, siyah ekran olursa bir öğeyi sil." }
                    t += " Saatin ekranına bak; görünmezse kadranlardan seç."
                    self.status = t
                } else {
                    self.status = m.contains("Bluetooth") ? m : m + "\nKIE OS kapalı mı ve saat yakında mı kontrol et, sonra tekrar dene."
                }
                self.statusColor = ok ? Color.okText : Color.badText
            }
        }
    }
}

struct ContentView: View {
    @StateObject var m = Model.shared
    @Environment(\.scenePhase) var phase
    @State var showDevices = false
    @State var showMoney = false
    @AppStorage("appBg") var appBg = 0
    /// Araçlar › Hatırlatma bölümü açık mı
    @AppStorage("hatirlatAcik") var remOpen = false
    @AppStorage("widgetOnOpen") var widgetOnOpen = false
    @State var appBgRev = 0
    @State var showTest = false
    @State var pick: PhotosPickerItem?
    @State var drag: CGSize = .zero
    @State var dragKey: String?
    @State var dragName = ""
    func dist(_ r: CGRect, _ p: CGPoint) -> CGFloat { hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY)) }
    @State var showGallery = false
    @State var showTheme = false
    @State var showBattery = false
    @State var showNotify = false
    @State var showSmart = false
    @State var extra: ExtraPage?
    @State var showDaily = false
    @State var showKr = false
    @State var pack: FacePack? = nil
    @State var showQcy = false
    @State var showProbe = false
    @State var showEditor = false

    @AppStorage(AppTint.key) private var tone = ""
    var acc: Color {
        if !tone.isEmpty { return AppTint.color(tone) }
        let c = Renderer.colors[min(m.d.color, Renderer.colors.count - 1)]
        // aydınlıkta kadranın rengi (beyaz, sarı) okunmayabilir: mor kullanılır
        return Color.dyn(UIColor(red: c[0] / 255, green: c[1] / 255, blue: c[2] / 255, alpha: 1), UIColor(red: 0.44, green: 0.31, blue: 0.96, alpha: 1))
    }
    @AppStorage("look") var look = 2
    @State var showTab = 0
    @State var infoOpen: Set<String> = []

    enum Panel: String, Identifiable {
        case sablon, arka, goster, baglanti, pil, simgeler, ogeler, takvim, sayac, hava, ayar, rehber
        var id: String { rawValue }
        var title: String {
            switch self {
            case .sablon: return "Yazı ve arka plan"
            case .arka: return "Arka plan ve renk"
            case .goster: return "Kadranda görünenler"
            case .baglanti: return "Bağlantı simgesi"
            case .pil: return "Pil simgesi"
            case .simgeler: return "Simgeler"
            case .ogeler: return "Öğeleri sil ve geri yükle"
            case .takvim: return "Takvim notları"
            case .hava: return "Hava ve güncelleme"
            case .ayar: return "Saat ayarları"
            case .rehber: return "Rehber"
            case .sayac: return "Sayaç ve zamanlayıcı"
            }
        }
    }
    @State var panel: Panel?
    @State var iconTab = 0
    @State var customMin = 25
    @State var showHelp = false
    @State var showWay = false
    @State var showWalk = false
    @State var showCounters = false
    @State private var showAlerts = false
    @State private var showCountersHome = false

    static var violet: Color { AppTint.now }
    static let cardFill = Color.tone(0.13).opacity(0.94)

    /// Renkli simge, ad ve sağda kısa değer: liste satırı
    func row(_ icon: String, _ color: Color, _ title: String, _ value: String = "", _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                rowIcon(icon, color)
                Text(title).font(.system(size: 17, weight: .medium)).foregroundColor(.uiInk).lineLimit(1).minimumScaleFactor(0.8).layoutPriority(1)
                Spacer(minLength: 6)
                Text(value).font(.system(size: 14.5)).foregroundColor(Color.tone(0.62)).lineLimit(1)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(Color.tone(0.42))
            }
            .padding(.horizontal, 14).frame(height: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    func rowIcon(_ icon: String, _ color: Color) -> some View {
        Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
            .frame(width: 32, height: 32).background(RoundedRectangle(cornerRadius: 8.5).fill(color)
                .overlay(RoundedRectangle(cornerRadius: 8.5).fill(LinearGradient(colors: [Color.white.opacity(0.2), Color.black.opacity(0.06)], startPoint: .top, endPoint: .bottom))))
    }
    var line: some View { Rectangle().fill(Color.tone(0.24)).frame(height: 0.7).padding(.leading, 59) }
    /// AnyView: iç içe türler çok büyüyünce iPhone'un 1 MB'lık yığını taşıyor ve sayfa açılırken uygulama kapanıyordu
    func card<V: View>(@ViewBuilder _ v: () -> V) -> AnyView {
        AnyView(VStack(spacing: 0, content: v).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill)))
    }

    /// Denetim: -sayfa sekme2 (sekme numarası)
    @State var tab = CommandLine.arguments.firstIndex(of: "-sayfa").flatMap { i in i + 1 < CommandLine.arguments.count ? Int(CommandLine.arguments[i + 1].replacingOccurrences(of: "sekme", with: "")) : nil } ?? 0

    func header(_ t: String) -> some View { Text(t).font(.system(size: 31, weight: .bold)) }
    func group(_ t: String) -> some View {
        Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Color.tone(0.62)).padding(.leading, 6).padding(.top, 8)
    }
    var credit: some View {
        Text("Yönetici: Ali Kıyak").font(.footnote).foregroundColor(Color.tone(0.42)).frame(maxWidth: .infinity).padding(.top, 6)
    }

    var linked: Bool { m.deviceId != nil && m.deviceName.contains("bağlı") }
    var watchName: String {
        m.deviceId == nil ? "Saat seçilmedi" : m.deviceName.replacingOccurrences(of: " (bağlı)", with: "").replacingOccurrences(of: " (kayıtlı)", with: "")
    }
    var dot: some View { Circle().fill(linked ? Color(red: 0.19, green: 0.82, blue: 0.35) : Color.tone(0.4)).frame(width: 8, height: 8) }
    func pickWatch() { m.up.scan(); showDevices = true }

    var favList: [Int] { UserDefaults.standard.array(forKey: "favs") as? [Int] ?? [] }
    func toggleFav() {
        var f = favList
        if let i = f.firstIndex(of: m.d.template) { f.remove(at: i) } else { f.append(m.d.template) }
        UserDefaults.standard.set(f, forKey: "favs")
        favRev += 1
    }
    @State var favRev = 0
    var faceName: String { Gallery.name(m.d.template) ?? Renderer.templates[min(m.d.template, Renderer.templates.count - 1)] }

    /// Başarılı gönderim tek satır; uyarı ya da hata varsa bütün yazı
    var shortStatus: String? {
        let s = m.status
        guard !m.busy, s.hasPrefix("Kadran ve hava durumu saate gönderildi. ("), !["Dikkat", "küçültüldü", "yumuşatıldı", "çıkarıldı"].contains(where: { s.contains($0) }),
              let a = s.firstIndex(of: "("), let b = s[a...].range(of: " KB") else { return nil }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let at = (UserDefaults.standard.object(forKey: "lastFace") as? Date).map { " · " + f.string(from: $0) } ?? ""
        return "✓ Gönderildi" + at + " · " + String(s[s.index(after: a)..<b.upperBound])
    }
    @ViewBuilder var statusLine: some View {
        if m.busy { ProgressView(value: m.progress).tint(ContentView.violet) }
        if let s = shortStatus {
            Text(s).font(.footnote).foregroundColor(m.statusColor).frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 4)
        } else if !m.status.isEmpty {
            Text(m.status).font(.caption).foregroundColor(m.statusColor).frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 4)
        }
    }

    // 1. sekme: kadranı seç, düzenle, gönder
    var faceTab: AnyView { AnyView(faceTabBody) }
    private var faceTabBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    header("Kadran")
                    Spacer()
                    Button(action: pickWatch) {
                        HStack(spacing: 7) { dot; Text(watchName).font(.system(size: 14.5, weight: .medium)).foregroundColor(.uiInk).lineLimit(1) }
                            .padding(.horizontal, 14).frame(height: 36).background(Capsule().fill(Color.tone(0.18)))
                    }
                    .buttonStyle(.plain)
                }
                // önizleme küçültülür; sürükleme kendi ölçüsünde çalışır
                watch.scaleEffect(0.84).frame(width: 270 * 0.84, height: 270 * 502 / 410 * 0.84).frame(maxWidth: .infinity)
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        (Text(FaceNumber.label(m.d.template)).foregroundColor(ContentView.violet) + Text(faceName)).font(.system(size: 18, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        let fav = favRev >= 0 && favList.contains(m.d.template)
                        Button(action: toggleFav) {
                            Image(systemName: fav ? "heart.fill" : "heart").font(.system(size: 18))
                                .foregroundColor(fav ? Color(red: 1, green: 0.3, blue: 0.4) : Color.tone(0.6)).frame(width: 34, height: 30).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    HStack(spacing: 8) {
                        Text(DepthFace.line(m.d.template) ?? "Öğeleri sürükleyerek taşıyabilirsin").font(.caption).foregroundColor(.gray)
                        if m.d.hasOffsets { Button("Sıfırla") { m.d.resetOffsets() }.font(.caption.weight(.semibold)) }
                    }
                }
                .frame(maxWidth: .infinity)
                if !m.dropped.isEmpty {
                    Text("Kadranda yer kalmadığı için çıkarıldı: " + m.dropped.joined(separator: ", ") + ". Başka bir öğeyi silersen geri gelir.")
                        .font(.caption).foregroundColor(.orange)
                }
                HStack(spacing: 10) {
                    Button { m.send() } label: {
                        Text(m.busy ? "Gönderiliyor…" : "Saate gönder").font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 52).background(RoundedRectangle(cornerRadius: 17).fill(ContentView.violet))
                    }
                    // favoriler arasında sırayla gezinme (saat bizim kadranlardan yalnız birini tutuyor)
                    if favList.contains(where: { !FaceNumber.hidden($0) }) {
                        Button { _ = m.nextFavorite() } label: {
                            Image(systemName: "forward.fill").font(.system(size: 18, weight: .semibold)).foregroundColor(.uiInk)
                                .frame(width: 58, height: 52).background(RoundedRectangle(cornerRadius: 17).stroke(ContentView.violet, lineWidth: 1.5))
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Sıradaki favori kadran")
                    }
                }
                .buttonStyle(.plain).disabled(m.busy).opacity(m.busy ? 0.7 : 1)
                statusLine
                card {
                    row("square.grid.2x2.fill", ContentView.violet, "Tema galerisi") { showGallery = true }
                    line
                    // Ali'nin isteği (29.12.2026): sayaçlar açılış ekranından da açılsın
                    row("stopwatch.fill", Color(red: 0.14, green: 0.63, blue: 0.42), "Sayaçlar", !Timers.running.isEmpty ? "\(Timers.running.count) çalışıyor" : Coach.active && Coach.plan?.kind == .pomodoro ? "Pomodoro çalışıyor" : "") { showCountersHome = true }
                        .sheet(isPresented: $showCountersHome) { countersPage }
                    line
                    row("wand.and.stars", .pink, "Yapay zekâ kadranı") { extra = .ai }
                    line
                    Group {
                        row("iphone.and.arrow.forward", .teal, "Ortak tema", ThemePair.current?.name ?? "") { showTheme = true }
                            .sheet(isPresented: $showTheme) { AnyView(ThemePairPage(m: m)) }
                        line
                    }
                    row("textformat", .orange, "Yazı ve arka plan", styleName) { panel = .sablon }
                    line
                    row("eye.fill", .blue, "Kadranda görünenler", m.d.hidden.isEmpty ? "" : "\(m.d.hidden.count) silinen") { panel = .goster }
                }
                credit
            }
            .padding(18)
        }
    }

    var heroCard: some View {
        VStack(spacing: 14) {
            heroTop
            BatteryRows(battery: m.battery, stamp: m.lastSync, open: $showBattery)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 24).fill(ContentView.cardFill))
    }
    var heroTop: some View {
        HStack(spacing: 16) {
            Button { showBattery = true } label: {
                ZStack {
                    let v = m.battery ?? 0
                    Circle().stroke(Color.tone(0.24), lineWidth: 8)
                    Circle().trim(from: 0, to: CGFloat(v) / 100)
                        .stroke(BatteryView.tone(v), style: StrokeStyle(lineWidth: 8, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text(m.battery.map { "%\($0)" } ?? "—").font(.system(size: 22, weight: .bold)).foregroundColor(.uiInk)
                }
                .frame(width: 84, height: 84)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(watchName).font(.system(size: 21, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        HStack(spacing: 7) { dot; Text(linked ? "Bağlı" : "Bağlı değil").lineLimit(1).minimumScaleFactor(0.8) }.font(.system(size: 14.5)).foregroundColor(Color.tone(0.77))
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 8) {
                        Button("Saati seç", action: pickWatch).font(.system(size: 14, weight: .medium)).foregroundColor(.uiInk)
                            .padding(.horizontal, 12).frame(height: 36).background(Capsule().fill(Color.tone(0.24))).buttonStyle(.plain)
                    }.fixedSize()
                }
                // düğmelerin altında, satırın tamamını kullanır: saat kesilmesin
                Text("Hava güncellendi: " + (m.lastSync.map { $0.formatted(date: .omitted, time: .shortened) } ?? "—")).font(.system(size: 14.5)).foregroundColor(Color.tone(0.77)).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // 5. sekme: saatin ve uygulamanın ayarları (eskiden Saatim'deki dişlide)
    private var settingsTab: some View {
        NavigationView {
            WatchSettings(m: m, acc: acc, bgRev: $appBgRev, testFile: { showTest = true })
                .navigationTitle("Ayarlar").navigationBarTitleDisplayMode(.large)
        }.navigationViewStyle(.stack)
    }

    // 2. sekme: saatin kendisi
    var watchTab: AnyView { AnyView(watchTabBody) }
    private var watchTabBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                header("Saatim")
                heroCard
                if m.busy || (shortStatus == nil && !m.status.isEmpty) { statusLine }
                group("Saat")
                card { row("applewatch.radiowaves.left.and.right", Color(red: 1, green: 0.45, blue: 0.1), "Saatimi bul", "Saatte ekran açılır") { if !m.busy { m.findWatch() } } }
                group("Saate gidenler")
                card {
                    row("cloud.fill", .blue, "Hava ve güncelleme", m.auto ? "Otomatik" : "Kapalı") { panel = .hava }
                    line
                    row("person.2.fill", .orange, "Rehber", "\(m.kisiler.count) kişi") { panel = .rehber }
                }
                group("Otomatik")
                card { row("sparkles", ContentView.violet, "Akıllı özellikler", "Uyarılar") { showSmart = true } }
                credit
            }
            .padding(18)
        }
    }

    /// Sayaçlarım, Pomodoro ve gün sayacı bir arada
    var countersPage: some View {
        NavigationView {
            Form {
                Section {
                    NavigationLink { counterPage("Sayaçlarım") { AnyView(TimersPage()) } } label: { SetRow(icon: "stopwatch.fill", color: Color(red: 0.14, green: 0.63, blue: 0.42), title: "Sayaçlarım", note: Timers.running.isEmpty ? "Çay, fırın, çamaşır gibi kendi sayaçların" : "\(Timers.running.count) çalışıyor") }
                    NavigationLink { counterPage("Pomodoro") { AnyView(PomodoroPage()) } } label: { SetRow(icon: "hourglass", color: ContentView.violet, title: "Pomodoro", note: Coach.active && Coach.plan?.kind == .pomodoro ? "Çalışıyor" : "Çalışma ve mola") }
                    NavigationLink { counterPage("Kaç gün kaldı") { AnyView(VStack(alignment: .leading, spacing: 12) { panelContent(.sayac) }) } } label: { SetRow(icon: "calendar.badge.clock", color: .orange, title: "Kaç gün kaldı ve zamanlayıcı", note: m.timerEnd != nil ? "Zamanlayıcı çalışıyor" : m.d.showCounter ? m.d.counterText : "Kadranda gün sayar") }
                    Button { showAlerts = true } label: { SetRow(icon: "bell.badge.fill", color: Color(red: 0.95, green: 0.35, blue: 0.35), title: "Uyarılar", note: "Pil, ilaç, yağmur, randevu kadranda çıksın") }
                        .buttonStyle(.plain).sheet(isPresented: $showAlerts) { StripEditor(m: m) }
                }
            }
            .navigationTitle("Sayaçlar").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { showCounters = false; showCountersHome = false } }
        }.navigationViewStyle(.stack)
    }
    private func counterPage(_ t: String, _ v: () -> AnyView) -> some View {
        ScrollView { v().padding(18) }.background(Color.uiPage.ignoresSafeArea()).navigationTitle(t).navigationBarTitleDisplayMode(.inline)
    }

    // 4. sekme: günlük işler
    var toolsTab: AnyView { AnyView(toolsTabBody) }
    private var toolsTabBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                header("Araçlar")
                card { row("questionmark.circle.fill", ContentView.violet, "Ne nerede", "Düğmeleri bul") { showHelp = true } }.sheet(isPresented: $showHelp) { HelpPage(open: openPage) }
                group("Zaman")
                card {
                    row("stopwatch.fill", Color(red: 0.14, green: 0.63, blue: 0.42), "Sayaçlar", !Timers.running.isEmpty ? "\(Timers.running.count) çalışıyor" : Coach.active && Coach.plan?.kind == .pomodoro ? "Pomodoro çalışıyor" : "") { showCounters = true }
                    line
                    row("calendar", .red, "Takvim notları", "\(CalMarks.upcoming().count) yaklaşan") { panel = .takvim }
                }
                .sheet(isPresented: $showCounters) { countersPage }
                group("Günlük")
                card {
                    row("sun.max.fill", Color(red: 1, green: 0.72, blue: 0), "Günlük hayat", "Kamera, liste, namaz") { showDaily = true }
                    line
                    row("location.north.circle.fill", Color(red: 0.31, green: 0.72, blue: 0.38), "Yön bul", "Arabana ya da kaydettiğin yere") { showWay = true }
                    line
                    row("figure.walk", Color(red: 0.16, green: 0.66, blue: 0.53), PackFace.walk, WalkTrack.shared.on ? "Yürüyüş sürüyor" : TripCard.walk.map { "Son: " + $0.kmText + " km" } ?? "Yolunu saate çizer") { showWalk = true }
                    line
                    row("cart.fill", .green, "Market ve faturalar", Money.bills.map { "Bu ay \(Money.tl($0.monthTotal))" } ?? "") { showMoney = true }
                    if PcSaat.shared.linked {
                        line
                        row("desktopcomputer", Color(red: 0.25, green: 0.52, blue: 0.96), "PC saat panosu", "Bağlı") { PcSaat.shared.manage() }
                    }
                }
                .sheet(isPresented: $showWay) { WayPage(m: m) }
                .sheet(isPresented: $showWalk) { PackSheet(name: PackFace.walk, m: m) }
                Button { withAnimation(.easeInOut(duration: 0.2)) { remOpen.toggle() } } label: {
                    HStack(spacing: 8) {
                        group("Hatırlatma"); Spacer()
                        Text(remOpen ? "Kapat" : "16 bölüm · Aç").font(.system(size: 14, weight: .medium)).foregroundColor(ContentView.violet).padding(.top, 8)
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundColor(ContentView.violet).rotationEffect(.degrees(remOpen ? 180 : 0)).padding(.top, 8).padding(.trailing, 6)
                    }.frame(minHeight: 40).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityHint(remOpen ? "Kapatır" : "Açar")
                if remOpen {
                card {
                    row("car.fill", .blue, "Araç günleri", CarDays.short) { extra = .cardays }
                    line
                    row("mappin.and.ellipse", .red, "Yer hatırlatma", "Bir yere gelince") { extra = .place }
                    line
                    row("birthday.cake.fill", .pink, PackFace.days, SpecialDays.all().first.map { "\($0.name) · \(DayBell.word($0.left))" } ?? "Doğum günü, bayram") { extra = .days }
                    line
                    row("note.text", .yellow, PackFace.note, QuickNotes.list.isEmpty ? "Siri ile de yazılır" : "\(QuickNotes.list.count) not") { extra = .note }
                    line
                    row("message.fill", .green, "Eşinden not", "SMS ile yazar, saatine gelir") { extra = .partner }
                    line
                    row("iphone.slash", .red, "Telefonu unutma", PhoneLeft.on ? "Açık" : "Uzaklaşınca saat titrer") { extra = .forget }
                    line
                    row("calendar.badge.checkmark", .green, PackFace.pay, PayDay.left.map { DayBell.word($0) } ?? "Gününü seç") { extra = .pay }
                    line
                    row("moon.stars.fill", .indigo, PackFace.ram, Ramadan.day().map { "\($0). gün" } ?? SpecialDays.religious("Ramazan").map { DayBell.word(DayBell.left($0.date)) } ?? "") { extra = .ramadan }
                    line
                    row("list.bullet.clipboard.fill", .purple, PackFace.jobs, WorkPlan.next().map { DayBell.text($0.items[0].at, $0.off == 0 ? "HH:mm" : "EEEE HH:mm") + " · " + $0.items[0].name } ?? "Günün işleri saatte") { extra = .jobs }
                    line
                    row("drop.fill", .blue, PackFace.water, "\(WaterCardState.liter(Water.ml)) / \(WaterCardState.liter(Water.goal)) L") { extra = .water }
                    line
                    row("photo.on.rectangle", .orange, PackFace.memory, "Galerinden, her gün başka") { extra = .memory }
                    line
                    row("briefcase.fill", .brown, PackFace.exit, ExitClock.left.map { WeekSum.hm($0) } ?? "Vardiya bitişine kalan") { extra = .exit }
                    line
                    row("moon.zzz.fill", .indigo, PackFace.night, GoodNight.auto ? "Her akşam kendiliğinden" : "Yarının havası ve işi") { extra = .night }
                    line
                    row("house.fill", .teal, PackFace.home, HomeWay.home == nil ? "Ev yerini seç" : HomeWay.trip == nil ? "Yola çıkınca bas" : "Yoldasın") { extra = .homeway }
                    line
                    row("quote.opening", .brown, PackFace.saying, "Her sabah yeni atasözü") { extra = .saying }
                    line
                    row("snowflake", .cyan, "Özel gün süsü", Festive.kinds.indices.contains { Festive.on($0) } ? "Açık" : "Kapalı") { extra = .festive }
                }
                }
                group("Diğer saatlerim")
                card {
                    row("circle.circle", .orange, "Kr saat", "Yuvarlak kadranlar") { showKr = true }
                    line
                    row("applewatch", .green, "QCY saat", "QCY Watch GTS") { showQcy = true }
                    line
                    row("questionmark.circle", .blue, "Başka saat tanı", "Yalnız bilgi okur") { showProbe = true }
                }
                credit
            }
            .padding(18)
        }
    }

    var body: some View {
        TabView(selection: $tab) {
            faceTab.background(AppBackground(index: appBg, rev: appBgRev).ignoresSafeArea())
                .tabItem { Label("Kadran", systemImage: "applewatch.watchface") }.tag(0)
            watchTab.background(AppBackground(index: appBg, rev: appBgRev).ignoresSafeArea())
                .tabItem { Label("Saatim", systemImage: "applewatch") }.tag(1)
            AnyView(HealthView(m: m))
                .tabItem { Label("Sağlık", systemImage: "heart.fill") }.tag(2)
            toolsTab.background(AppBackground(index: appBg, rev: appBgRev).ignoresSafeArea())
                .tabItem { Label("Araçlar", systemImage: "square.grid.2x2") }.tag(3)
            AnyView(settingsTab)
                .tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }.tag(4)
        }
        .tint(acc)
        .preferredColorScheme(Look.scheme(look))
        .onChange(of: look) { _ in DispatchQueue.main.async { Look.apply() } }
        .sheet(isPresented: $showDevices) { deviceSheet }
        .sheet(isPresented: $showBattery) { BatteryView(m: m) }
        .sheet(isPresented: $showSmart) { SmartView(m: m) }
        .sheet(item: $extra) { p in ExtraPageView(page: p, m: m) }
        .sheet(isPresented: $showKr) { KrView(.kr) }
        .sheet(isPresented: $showQcy) { KrView(.qcy) }
        .sheet(isPresented: $showProbe) { WatchProbeView() }
        .sheet(isPresented: $showDaily) { DailyView(m: m) }
        .sheet(isPresented: $showMoney) { MoneyView(m: m) }
        .sheet(item: $pack) { p in FacePackSheet(m: m, pack: p) }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            if WayFull.fresh, WayFull.on, WayFinder.shared.target != nil, !showWay { WayFull.fresh = false; tab = 3; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showWay = true } }
        }
        .onOpenURL { url in
            if url.isFileURL {
                if let p = FacePack.read(url) { tab = 0; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { pack = p } } else { m.status = "Bu kadran dosyası okunamadı."; m.statusColor = .red }
                return
            }
            if PcSaat.shared.open(url) { return }
            if ThemePair.back(url) { return }
            if let msg = ShiftSync.handle(url) {
                m.status = msg; m.statusColor = .green
                m.d.showShift = true; m.render(); m.send()
                return
            }
            if WayFinder.receive(url) { tab = 3; showWay = true; return }
            if let msg = StripAlert.receive(url) {
                m.status = msg; m.statusColor = .green; tab = 0
                m.render(); m.send()
                return
            }
            guard let msg = Money.handle(url) else { return }
            m.status = msg; m.statusColor = .green
            if m.d.showMoney { m.render(); m.send() }
            tab = 3; showMoney = true
        }
        .sheet(isPresented: $showEditor) { EditorView(m: m) }
        .sheet(isPresented: $showGallery) {
            GalleryView(design: m.d, choose: { t in m.d.template = t; showGallery = false },
                        custom: { showGallery = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showEditor = true } })
        }
        .sheet(item: $panel) { p in panelSheet(p) }
        .onChange(of: phase) { p in
            if p == .active {
                Look.apply()
                m.lastSync = UserDefaults.standard.object(forKey: "lastSync") as? Date; m.autoSync()
                m.refreshFaceIfStale()
                // gökyüzü fotoğrafı değişmesi gerekiyorsa (alacakaranlık, güneş, hava) kadranı şimdi gönder
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["gokyuzu", "alaca-aksam", "alaca-sabah"])
                if Gallery.baked(m.d.template), m.deviceId != nil, UserDefaults.standard.string(forKey: "faceSky") != Model.skyKey() || SkyAuto.hoursOld {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) { m.sendIfChanged() }
                }
                if let v = m.battery { m.shareBattery(v) }   // kilit ekranı pili süresi dolduysa yeniden başlar
                if widgetOnOpen { WidgetCenter.shared.reloadAllTimelines() }
            }
            if p == .background { BackgroundSync.shared.schedule() }
        }
        .onAppear { Look.apply(); DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { m.autoSync() }; AppExpiry.schedule(); openPanelForCheck() }
        .fileImporter(isPresented: $showTest, allowedContentTypes: [.data]) { r in
            if case .success(let url) = r {
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    if url.lastPathComponent.lowercased().hasSuffix(".hava") {
                        m.sendWeatherBytes([UInt8](data), label: "Test hava: \(url.lastPathComponent)")
                    } else {
                        m.send(file: data, label: "Test: \(url.lastPathComponent) (kimlik \(FaceBuilder.crc16(data)))")
                    }
                }
            }
        }
    }

    /// Ne nerede sayfasından seçilen yer
    func openPage(_ go: String) {
        let a = go.split(separator: ":").map(String.init)
        if a.count == 2, a[0] == "tab" { tab = Int(a[1]) ?? 0; return }
        if go == "panel:ayar" { tab = 4; return }
        if a.count == 2, a[0] == "panel" { panel = Panel(rawValue: a[1]); return }
        switch go {
        case "gallery": showGallery = true
        case "tema": tab = 0; showTheme = true
        case "battery": showBattery = true
        case "health": tab = 2
        case "counters": tab = 3; showCounters = true
        case "kr": showKr = true
        case "daily": showDaily = true
        case "money": showMoney = true
        case "smart": showSmart = true
        default: extra = ExtraPage(rawValue: go)
        }
    }

    /// Denetim: -panel goster -bolum 0 sayfayı kendiliğinden açar
    func openPanelForCheck() {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: "-panel"), i + 1 < a.count, let p = Panel(rawValue: a[i + 1]) else { return }
        if let j = a.firstIndex(of: "-bolum"), j + 1 < a.count { showTab = Int(a[j + 1]) ?? 0 }
        if let k = a.firstIndex(of: "-kadran"), k + 1 < a.count, let t = Int(a[k + 1]) { m.d.template = t }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { panel = p }
    }

    func panelSheet(_ p: Panel) -> AnyView { AnyView(panelSheetBody(p)) }
    private func panelSheetBody(_ p: Panel) -> some View {
        NavigationView {
            if p == .hava || p == .ayar {
                Group {
                    if p == .hava { WeatherSettings(m: m, acc: acc) } else {
                        WatchSettings(m: m, acc: acc, bgRev: $appBgRev, testFile: { panel = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showTest = true } })
                    }
                }
                .navigationTitle(p.title).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Bitti") { panel = nil } }
            } else {
            VStack(spacing: 0) {
                // önizleme sabit: aşağı kaydırınca da üstte görünür kalır
                if [.sablon, .arka, .goster, .baglanti, .pil, .simgeler, .ogeler, .sayac].contains(p), let img = m.preview {
                    Image(uiImage: img).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit)
                        .frame(height: p == .goster ? 172 : 190).clipShape(RoundedRectangle(cornerRadius: p == .goster ? 29 : 26))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8).padding(.bottom, 10)
                    if p == .goster {
                        seg(["Göster", "Yazı", "Boyut", "Simge", "Silinen"], showTab) { showTab = $0 }.padding(.horizontal, 18).padding(.bottom, 6)
                    } else { Divider().opacity(0.4) }
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        panelContent(p)
                    }
                    .padding(18).padding(.top, p == .goster ? -12 : 0)
                }
                .id(showTab)   // bölüm değişince baştan başlasın
            }
            .background(AppBackground(index: appBg, rev: appBgRev).ignoresSafeArea())
            .navigationTitle(p.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { panel = nil } }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showNotify) { NotifyView(m: m) }
    }

    func iconSettings(_ t: Int) -> AnyView { AnyView(iconSettingsBody(t)) }
    @ViewBuilder private func iconSettingsBody(_ t: Int) -> some View {
        switch t {
        case 0:
                Toggle("Bağlantı simgesini göster", isOn: $m.d.showLink).tint(acc)
                if m.d.showLink {
                    section("Biçim")
                    chips(Renderer.linkStyles, m.d.linkStyle ?? 0) { m.d.linkStyle = $0 }
                    section("Renk")
                    colorRow(Renderer.linkColors, m.d.linkColor ?? 0, 36) { m.d.linkColor = $0 }
                    section("Boyut")
                    sizeRow("baglanti", "Boyut")
                    Text("Bağlıyken seçtiğin renkte, kopunca gri görünür. Yerini önizlemede sürükleyerek değiştirebilirsin.").font(.footnote).foregroundColor(.gray)
                }
        case 1:
                Toggle("Pil yüzdesini göster", isOn: $m.d.battery).tint(acc)
                section("Biçim")
                chips(Renderer.batStyles, m.d.batStyle ?? 0) { m.d.batStyle = $0 }
                section("Yazılış")
                chips(["Simge önde: %85", "Sonda: 85% simge"], m.d.batOrder ?? 0) { m.d.batOrder = $0 }
                section("Renk")
                Toggle("Rengini ben seçeyim", isOn: Binding(get: { m.d.batColor != nil }, set: { m.d.batColor = $0 ? 0 : nil })).tint(acc)
                if m.d.batColor != nil { colorRow(Renderer.linkColors, m.d.batColor ?? 0, 36) { m.d.batColor = $0 } }
                section("Boyut")
                sizeRow("pil", "Boyut")
                Text("Kapalıyken simge kadranın kendi rengini kullanır. Yerini önizlemede sürükleyerek değiştirebilirsin.").font(.footnote).foregroundColor(.gray)
        case 2:
            section("Biçim")
            chips(Renderer.wxIconStyles, m.d.wxIconStyle ?? 0) { m.d.wxIconStyle = $0 }
            if (m.d.wxIconStyle ?? 0) > 0 {
                section("Renk")
                colorRow(Renderer.linkColors, m.d.wxIconColor ?? 1, 36) { m.d.wxIconColor = $0 }
            }
            section("Yeri")
            chips(["Derecenin önünde", "Derecenin arkasında"], (m.d.wxIconAfter ?? false) ? 1 : 0) { m.d.wxIconAfter = $0 == 1 }
            Text("Önündeyken tek haneli sıcaklıkta (1°, 5°) bulutla sayı arasında boşluk kalır; arkasında boşluk olmaz.").font(.footnote).foregroundColor(.gray)
            section("Boyut")
            sizeRow("hava", "Boyut")
            if m.d.showWxTime { sizeRow("havasaat", "Hava güncellendi") }
            Text("Renkli: güneş sarı, bulut gri gibi. Tek renk ve Neon seçtiğin renkte çizilir. Hava simgesi olan bütün kadranlara uygulanır.").font(.footnote).foregroundColor(.gray)
        case 3:
            section("Biçim")
            chips(Renderer.stepStyles, m.d.stepStyle ?? 0) { m.d.stepStyle = $0 }
            section("Renk")
            Toggle("Rengini ben seçeyim", isOn: Binding(get: { m.d.stepColor != nil }, set: { m.d.stepColor = $0 ? 0 : nil })).tint(acc)
            if m.d.stepColor != nil { colorRow(Renderer.linkColors, m.d.stepColor ?? 0, 36) { m.d.stepColor = $0 } }
            section("Boyut")
            sizeRow("adim", "Boyut")
        case 5:
            let bare = Renderer.bare(m.d.template), on = bare ? m.d.extra("digi") : m.d.digiOn == true
            // birebir kadranlarda seçim yalnız o kadranındır
            Toggle("Dijital saat ekle", isOn: Binding(get: { on }, set: { v in if bare { m.d.setExtra("digi", v) } else { m.d.digiOn = v } })).tint(acc)
            if on {
                section("Yazı tipi")
                chips(["Yarı kalın", "Kalın", "İnce", "Dar"], [2, 1, 3, 0].firstIndex(of: m.d.digiFont ?? 2) ?? 0) { m.d.digiFont = [2, 1, 3, 0][$0] }
                section("Renk")
                colorRow(Renderer.linkColors, m.d.digiColor ?? 1, 36) { m.d.digiColor = $0 }
                section("Boyut")
                sizeRow("dijital", "Boyut")
                if m.dropped.contains("Dijital saat") { Text("Bu kadranda yer kalmadı; dijital saat eklenemiyor. \"Silinen\" bölümünden birkaç öğeyi kaldır ya da saati küçült.").font(.footnote).foregroundColor(.orange) }
                else if !m.allGroups.contains(where: { $0.0 == "dijital" }) { Text("Bu kadranda dijital saat zaten var.").font(.footnote).foregroundColor(.orange) }
                Text("Önizlemede sürükleyerek istediğin yere koy. Her kadranda yeri ayrı saklanır.").font(.footnote).foregroundColor(.gray)
            }
        default:
            section("Biçim")
            chips(Renderer.heartStyles, m.d.heartStyle ?? 0) { m.d.heartStyle = $0 }
            section("Renk")
            Toggle("Rengini ben seçeyim", isOn: Binding(get: { m.d.heartColor != nil }, set: { m.d.heartColor = $0 ? 6 : nil })).tint(acc)
            if m.d.heartColor != nil { colorRow(Renderer.linkColors, m.d.heartColor ?? 6, 36) { m.d.heartColor = $0 } }
            section("Boyut")
            sizeRow("nabiz", "Boyut")
        }
    }

    // "Arka plan ve renk" artık "Şablon ve yazı tipi" sayfasının içinde
    @ViewBuilder var arkaContent: some View {
        section("Arka plan")
        chips(Renderer.styles, m.d.style) { m.d.style = $0 }
        if m.d.style == Renderer.stylePhoto || Gallery.usesPhoto(m.d.template) {
            PhotosPicker(selection: $pick, matching: .images) {
                Label(m.photo == nil ? "Fotoğraf seç" : "Fotoğrafı değiştir", systemImage: "photo")
            }
            .onChange(of: pick) { item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                        await MainActor.run { m.photo = img.downsized(maxSide: 1200) }
                    }
                }
            }
        }
        section("Renk")
        colorRow(Renderer.colors, m.d.color, 40) { m.d.color = $0 }
    }

    // "Simgeler" artık "Kadranda göster" sayfasının içinde
    @ViewBuilder var simgelerContent: some View {
            Picker("", selection: $iconTab) { ForEach(0..<6, id: \.self) { Text(["Bağlantı", "Pil", "Hava", "Adım", "Nabız", "Saat"][$0]).tag($0) } }
                .pickerStyle(.segmented)
            iconSettings(iconTab)
    }

    var styleName: String {
        let t = m.d.template
        if TallFace.list.contains(Gallery.name(t) ?? "") { return TallFace.styles[TallFace.style(m.d)] }
        if t >= 100, Gallery.name(t) != "Boş tuval" { return FaceLook.styles[min(m.d.look.font ?? 0, FaceLook.styles.count - 1)] }
        return Renderer.fonts[min(m.d.font, Renderer.fonts.count - 1)]
    }
    @ViewBuilder var oldStyle: some View {
            section("Şablon")
            chips(Renderer.templates, m.d.template) { m.d.template = $0 }
            section("Saat yazı tipi")
            chips(Renderer.fontOrder.map { Renderer.fonts[$0] }, Renderer.fontOrder.firstIndex(of: m.d.font) ?? 0) { m.d.font = Renderer.fontOrder[$0] }
            section("Saat rengi")
            chips(Renderer.fills, m.d.fill) { m.d.fill = $0 }
            section("Saat konumu")
            chips(Renderer.positions, m.d.position) { m.d.position = $0 }
            section("Saat boyutu")
            Slider(value: Binding(get: { Double(m.d.size) }, set: { m.d.size = Int($0) }), in: 90...190).tint(acc)
            section("Işık gücü")
            Slider(value: Binding(get: { Double(m.d.glow) }, set: { m.d.glow = Int($0) }), in: 10...100).tint(acc)
            arkaContent
    }

    func panelContent(_ p: Panel) -> AnyView { AnyView(panelContentBody(p)) }
    @ViewBuilder private func panelContentBody(_ p: Panel) -> some View {
        switch p {
        case .sablon where TallFace.list.contains(Gallery.name(m.d.template) ?? ""):
            TallRows(m: m, acc: acc)
        case .sablon where m.d.template >= 100 && Gallery.name(m.d.template) != "Boş tuval":
            LookRows(m: m, acc: acc)
            DisclosureGroup("Şablon, renk ve öbür ayarlar") { VStack(alignment: .leading, spacing: 12) { AnyView(oldStyle) }.padding(.top, 10) }.tint(acc)
        case .sablon:
            AnyView(oldStyle)
        case .arka:
            arkaContent
        case .goster:
            showPage
        case .baglanti:
            iconSettings(0)
        case .takvim:
            CalMarksView(m: m)
        case .ogeler:
            Text("Bu kadrandaki öğeler. Kapattığın öğe kadrandan silinir; açınca geri gelir. Her kadran için ayrı saklanır.")
                .font(.footnote).foregroundColor(.gray)
            ForEach(m.allGroups, id: \.0) { g in
                Toggle(g.1, isOn: Binding(get: { !m.d.hidden.contains(g.0) }, set: { m.d.setHidden(g.0, !$0) })).tint(acc)
            }
            Button("Hepsini geri yükle") { m.d.restoreHidden() }.buttonStyle(Pill()).disabled(m.d.hidden.isEmpty)
            Text("Zemine çizili süsler (çizgiler, yazılar, sabit simgeler) silinemez; sadece canlı öğeler silinir. Sildikten sonra \"Saate gönder\"e bas.")
                .font(.footnote).foregroundColor(.gray)
        case .pil:
            iconSettings(1)
        case .simgeler:
            simgelerContent
        case .hava, .ayar: EmptyView()   // SettingsPages.swift
        case .sayac:
            section("Kadranda sayaç")
            Toggle("Sayacı kadranda göster", isOn: Binding(get: { m.d.showCounter }, set: { on in
                m.d.showCounter = on
                // ilk açılışta boş kalmasın: varsayılan yılbaşı geri sayımı
                if on && m.d.counterDate == nil {
                    let cal = Calendar.current
                    let ny = cal.date(from: DateComponents(year: cal.component(.year, from: Date()) + 1, month: 1, day: 1))!
                    m.d.counterDate = ny.timeIntervalSince1970
                    if (m.d.counterTitle ?? "").isEmpty { m.d.counterTitle = "Yılbaşına" }
                }
            })).tint(acc)
            if m.d.showCounter {
                Picker("", selection: Binding(get: { m.d.counterUp ?? false ? 1 : 0 }, set: { m.d.counterUp = $0 == 1 })) {
                    Text("Geri sayım").tag(0); Text("İleri sayım").tag(1)
                }.pickerStyle(.segmented)
                TextField(m.d.counterUp ?? false ? "Örn. Sigarayı bırakalı" : "Örn. Yılbaşına", text: Binding(get: { m.d.counterTitle ?? "" }, set: { m.d.counterTitle = String($0.prefix(24)) }))
                    .textFieldStyle(.roundedBorder)
                DatePicker(m.d.counterUp ?? false ? "Başlangıç tarihi" : "Hedef tarih",
                           selection: Binding(get: { Date(timeIntervalSince1970: m.d.counterDate ?? Date().timeIntervalSince1970) }, set: { m.d.counterDate = $0.timeIntervalSince1970 }),
                           displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "tr_TR"))
                Text("Kadranda: \"\(m.d.counterText)\". Sayı her gün kendiliğinden güncellenir (kadran arka planda yeniden gönderilir). Yerini önizlemede sürükleyerek değiştirebilirsin.")
                    .font(.footnote).foregroundColor(.gray)
            }
            section("Kalan gün kadranı")
            ForEach([1, 2], id: \.self) { i in
                TextField("Günün adı", text: Binding(get: { i == 1 ? m.d.dayTitle1 : m.d.dayTitle2 }, set: { v in
                    if i == 1 { m.d.dT1 = String(v.prefix(24)) } else { m.d.dT2 = String(v.prefix(24)) }
                })).textFieldStyle(.roundedBorder)
                DatePicker("Tarihi", selection: Binding(get: { i == 1 ? m.d.dayDate1 : m.d.dayDate2 }, set: { v in
                    if i == 1 { m.d.dD1 = v.timeIntervalSince1970 } else { m.d.dD2 = v.timeIntervalSince1970 }
                }), displayedComponents: .date).environment(\.locale, Locale(identifier: "tr_TR"))
            }
            Text("Bu iki gün \"Kalan gün\" kadranında görünür, yakın olan üstte durur. Gün sayısı her gün kısa yüklemeyle değişir. Burada değiştirdikten sonra Saate gönder'e bas.")
                .font(.footnote).foregroundColor(.gray)
            section("Zamanlayıcı")
            if let end = m.timerEnd {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let left = max(0, Int(end.timeIntervalSince(ctx.date)))
                    Text(String(format: "%02d:%02d", left / 60, left % 60)).font(.system(size: 48, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                }
                Button("Zamanlayıcıyı iptal et") { m.cancelTimer() }.buttonStyle(Pill(fill: Color(red: 0.6, green: 0.2, blue: 0.2)))
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach([1, 3, 5, 10, 15, 20, 30, 45, 60], id: \.self) { mn in
                        Button("\(mn) dk") { m.startTimer(minutes: mn) }.buttonStyle(Pill())
                    }
                }
                HStack {
                    Stepper("Özel: \(customMin) dk", value: $customMin, in: 1...600)
                    Button("Başlat") { m.startTimer(minutes: customMin) }.buttonStyle(Pill(fill: ContentView.violet)).frame(width: 100)
                }
            }
            Text("Süre dolunca uygulama saate doğrudan \"Süre doldu\" mesajı gönderir (uygulama arka planda bağlıyken). Ayrıca telefona da bildirim gelir.")
                .font(.footnote).foregroundColor(.gray)
        case .rehber:
            Text("Saatten arama yaparken görünecek kişiler (en fazla \(Kisi.max)).").font(.footnote).foregroundColor(.gray)
            ForEach(m.kisiler) { k in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(k.name).font(.callout)
                        Text(k.number).font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                    Button { m.kisiler.removeAll { $0 == k } } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(Color.tone(0.4)).font(.title3)
                    }
                }
                .padding(.vertical, 4)
            }
            HStack(spacing: 10) {
                Button("Kişi ekle") { ContactPicker.shared.present { m.addContacts($0) } }.buttonStyle(Pill())
                Button("Rehberi saate gönder") { m.sendContacts() }.buttonStyle(Pill(fill: ContentView.violet))
                    .disabled(m.busy || m.kisiler.isEmpty)
            }
            if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
        }
    }

    func sizeRow(_ key: String, _ name: String) -> some View {
        HStack {
            Text(name).font(.subheadline).lineLimit(1).minimumScaleFactor(0.8).frame(width: 124, alignment: .leading)
            Slider(value: Binding(get: { m.d.size(key) }, set: { m.d.setSize(key, $0) }), in: 0.6...2.0, step: 0.05).tint(acc)
            Text("%\(Int(m.d.size(key) * 100))").font(.footnote).foregroundColor(.gray).frame(width: 46, alignment: .trailing)
        }
    }

    func colorRow(_ list: [[CGFloat]], _ sel: Int, _ d: CGFloat, _ set: @escaping (Int) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(0..<list.count, id: \.self) { i in
                    let c = list[i]
                    Circle().fill(Color(red: c[0] / 255, green: c[1] / 255, blue: c[2] / 255))
                        .frame(width: d, height: d)
                        .overlay(Circle().stroke(sel == i ? Color.uiInk : Color.tone(0.24), lineWidth: sel == i ? 3 : 1))
                        .onTapGesture { set(i) }
                }
            }.padding(.vertical, 2)
        }
    }

    var watch: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 46).fill(LinearGradient(colors: [Color(white: 0.23), Color(white: 0.07), Color(white: 0.17)],
                                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            if let p = m.preview {
                Image(uiImage: p).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 36)).padding(10)
                    .gesture(DragGesture(minimumDistance: 4)
                        .onChanged { g in
                            if dragKey == nil {
                                let k = 410.0 / 250.0
                                let p = CGPoint(x: (g.startLocation.x - 10) * k, y: (g.startLocation.y - 10) * k)
                                // dokunulan öğe; yoksa en yakını (60 px içinde)
                                let hit = m.groupRects.first { $0.2.insetBy(dx: -12, dy: -12).contains(p) }
                                    ?? m.groupRects.min { dist($0.2, p) < dist($1.2, p) }.flatMap { dist($0.2, p) < 60 ? $0 : nil }
                                dragKey = hit?.0 ?? ""; dragName = hit?.1 ?? ""
                            }
                            drag = g.translation
                        }
                        .onEnded { g in
                            let k = 410.0 / 250.0
                            if let key = dragKey, !key.isEmpty {
                                let o = m.d.offset(key)
                                m.d.setOffset(key, (o.0 + Int(g.translation.width * k), o.1 + Int(g.translation.height * k)))
                            }
                            drag = .zero; dragKey = nil
                        })
                if drag != .zero {
                    Text(dragName.isEmpty ? "Burada taşınacak öğe yok" : "\(dragName) taşınıyor")
                        .font(.caption).padding(6).background(Capsule().fill(Color.black.opacity(0.7))).foregroundColor(.white)
                }
            }
        }
        .frame(width: 270, height: 270 * 502 / 410 + 0)
    }

    var deviceSheet: some View {
        NavigationView {
            List {
                if m.devices.isEmpty {
                    Text("Saat aranıyor… Saatin Bluetooth'u açık ve iPhone'a bağlı olsun.").foregroundColor(.gray)
                }
                ForEach(m.devices) { f in
                    Button { m.choose(f); showDevices = false } label: {
                        HStack { Text(f.name); Spacer(); if f.id == m.deviceId { Image(systemName: "checkmark") } }
                    }
                }
            }
            .navigationTitle("Saatini seç")
            .toolbar { Button("Yenile") { m.up.scan() } }
        }
    }

    func section(_ t: String) -> some View {
        Text(t).font(.system(size: 15, weight: .semibold)).padding(.top, 6)
    }

    func chips(_ items: [String], _ sel: Int, _ set: @escaping (Int) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<items.count, id: \.self) { i in
                    Text(items[i]).font(.system(size: 15))
                        .padding(.horizontal, 16).frame(height: 44)
                        .background(Capsule().fill(sel == i ? acc.opacity(0.35) : Color.tone(0.11)))
                        .overlay(Capsule().stroke(sel == i ? acc : Color.tone(0.17)))
                        .onTapGesture { set(i) }
                }
            }
        }
    }
}

extension UIImage {
    func downsized(maxSide: CGFloat) -> UIImage {
        let s = max(size.width, size.height)
        let k = min(1, maxSide / s)   // her zaman yeniden çiz: fotoğrafın yönü düzelsin
        let fmt = UIGraphicsImageRendererFormat.default()
        fmt.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: size.width * k, height: size.height * k), format: fmt).image { _ in
            draw(in: CGRect(origin: .zero, size: CGSize(width: size.width * k, height: size.height * k)))
        }
    }
}


/// Gri hap düğme
struct Pill: ButtonStyle {
    var fill: Color? = nil   // nil: gri düğme
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.callout).frame(maxWidth: .infinity).frame(height: 46)
            .background(Capsule().fill(fill ?? Color.tone(0.16))).foregroundColor(fill == nil ? Color.uiInk : Color.white)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}


/// Uygulamanın arka planı: hazır renkler ya da kendi fotoğrafın (karartılmış, bulanık)
struct AppBackground: View {
    let index: Int
    var rev = 0
    var thumb = false   // seçim listesinde her zaman kendi rengi
    @Environment(\.colorScheme) private var scheme
    init(index: Int, rev: Int = 0, thumb: Bool = false) { self.index = index; self.rev = rev; self.thumb = thumb }
    static let names = ["Siyah", "Gece mavisi", "Mor gece", "Okyanus", "Orman", "Gün batımı", "Grafit", "Fotoğrafım"]
    static var photoURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("appbg.jpg") }
    func lg(_ a: Color, _ b: Color) -> some View { LinearGradient(colors: [a, b], startPoint: .top, endPoint: .bottom) }
    func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
    var body: some View {
        if scheme == .light && !thumb { Color.uiPage } else { dark }
    }
    @ViewBuilder private var dark: some View {
        switch index {
        case 1: lg(c(14, 22, 52), c(4, 6, 14))
        case 2: lg(c(40, 18, 70), c(8, 4, 16))
        case 3: lg(c(6, 50, 70), c(2, 10, 18))
        case 4: lg(c(12, 46, 30), c(3, 10, 6))
        case 5: lg(c(80, 30, 40), c(14, 6, 12))
        case 6: lg(c(40, 42, 48), c(12, 12, 14))
        case 7:
            if let ui = UIImage(contentsOfFile: AppBackground.photoURL.path) {
                GeometryReader { g in
                    Image(uiImage: ui).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                        .blur(radius: 12).overlay(Color.black.opacity(0.55))
                }
                .id(rev)
            } else { lg(c(30, 30, 34), c(8, 8, 10)) }
        default: Color(red: 0.03, green: 0.03, blue: 0.04)
        }
    }
}
