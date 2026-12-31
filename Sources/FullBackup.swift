import SwiftUI
import UniformTypeIdentifiers

/// Tam yedek: ayarlar, sayaçlar, favoriler, kadran görünümleri, fotoğraflar, sağlık ve hava kayıtları tek dosyada. Yönetici: Ali Kıyak
enum FullBackup {
    static let ext = "kadranyedek"
    static let type = UTType(filenameExtension: ext) ?? .data
    private static var docs: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private static var domain: String { Bundle.main.bundleIdentifier ?? "com.alikiyak.kadranatolyesi" }
    /// Geri yüklemeden hemen önceki hal: beğenilmezse dönülür
    private static var before: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("onceki." + ext) }
    static var hasBefore: Bool { FileManager.default.fileExists(atPath: before.path) }
    /// Yarım kalmış gönderim gibi o ana ait işaretler yedeğe girmez
    private static let skip: Set<String> = ["facePending", "faceBroken", "backupAt"]

    static func make() -> Data? {
        var files: [String: Data] = [:]
        let root = docs.standardizedFileURL.path + "/"
        if let e = FileManager.default.enumerator(at: docs, includingPropertiesForKeys: [.isRegularFileKey]) {
            for case let u as URL in e {
                let p = u.standardizedFileURL.path
                guard p.hasPrefix(root), (try? u.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else { continue }
                let name = String(p.dropFirst(root.count))
                if name.hasPrefix("facecheck") || name.hasPrefix("sehir-") { continue }   // şehir resimleri yeniden iner
                if let d = try? Data(contentsOf: u) { files[name] = d }
            }
        }
        let set = (UserDefaults.standard.persistentDomain(forName: domain) ?? [:]).filter { !skip.contains($0.key) }
        return try? PropertyListSerialization.data(fromPropertyList: ["kind": "kadran-tam-yedek", "version": 1, "date": Date(), "settings": set, "files": files] as [String: Any], format: .binary, options: 0)
    }
    struct Info { let date: Date, faces: Int, timers: Int, settings: [String: Any], files: [String: Data] }
    static func read(_ d: Data) -> Info? {
        guard let p = try? PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any], p["kind"] as? String == "kadran-tam-yedek",
              let s = p["settings"] as? [String: Any], let f = p["files"] as? [String: Data] else { return nil }
        return Info(date: p["date"] as? Date ?? Date(), faces: (s["favs"] as? [Int] ?? []).count, timers: 0, settings: s, files: f)
    }
    static func open(_ u: URL) -> Info? {
        let ok = u.startAccessingSecurityScopedResource()
        defer { if ok { u.stopAccessingSecurityScopedResource() } }
        return (try? Data(contentsOf: u)).flatMap(read)
    }
    /// Hepsini yerine koyar. Uygulama eski bilgilerle açık olduğu için ardından kapanmalı.
    static func restore(_ i: Info, keep: Bool = true) -> Bool {
        let fm = FileManager.default
        if keep {
            // eski hal saklanamıyorsa hiçbir şeye dokunulmaz
            guard let now = make() else { return false }
            try? fm.createDirectory(at: before.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard (try? now.write(to: before, options: .atomic)) != nil else { return false }
        }
        for (n, d) in i.files where !n.hasPrefix("/") && !n.components(separatedBy: "/").contains("..") {
            let u = docs.appendingPathComponent(n)
            try? fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard (try? d.write(to: u, options: .atomic)) != nil else { return false }
        }
        UserDefaults.standard.setPersistentDomain(i.settings, forName: domain)
        UserDefaults.standard.synchronize()
        return true
    }
    static func undo() -> Bool {
        guard let d = try? Data(contentsOf: before), let i = read(d), restore(i, keep: false) else { return false }
        try? FileManager.default.removeItem(at: before)
        return true
    }
    static var last: Date? { UserDefaults.standard.object(forKey: "backupAt") as? Date }
    static func day(_ d: Date) -> String { d.formatted(.dateTime.day().month(.wide).hour().minute().locale(Locale(identifier: "tr_TR"))) }
}

struct FullBackupDoc: FileDocument {
    static var readableContentTypes: [UTType] { [FullBackup.type] }
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

/// Ayarlar › Yedekle ve paylaş: en üstte
struct FullBackupRows: View {
    @State private var doc: FullBackupDoc?
    @State private var saving = false
    @State private var picking = false
    @State private var found: FullBackup.Info?
    @State private var asking = false
    @State private var done = false
    @State private var note = ""
    @State private var bad = false
    var body: some View {
        Section {
            Button {
                if let d = FullBackup.make() { doc = FullBackupDoc(data: d); saving = true } else { bad = true; note = "Yedek hazırlanamadı." }
            } label: { Label("Hepsini yedekle", systemImage: "externaldrive.fill.badge.plus") }
            .fileExporter(isPresented: $saving, document: doc, contentType: FullBackup.type, defaultFilename: "Kadran Atolyesi yedek") { r in
                doc = nil
                if case .success = r { UserDefaults.standard.set(Date(), forKey: "backupAt"); bad = false; note = "Yedeklendi." }
                if case .failure(let e) = r { bad = true; note = "Kaydedilemedi: " + e.localizedDescription }
            }
            Button { picking = true } label: { Label("Yedekten geri yükle", systemImage: "arrow.counterclockwise") }
            .fileImporter(isPresented: $picking, allowedContentTypes: [FullBackup.type, .data]) { r in
                guard case .success(let u) = r else { return }
                if let i = FullBackup.open(u) { found = i; asking = true } else { bad = true; note = "Bu dosya tam yedek değil." }
            }
            .alert("Geri yüklensin mi?", isPresented: $asking, presenting: found) { i in
                Button("Geri yükle", role: .destructive) { if FullBackup.restore(i) { done = true } else { bad = true; note = "Geri yüklenemedi, hiçbir şey değişmedi." } }
                Button("Vazgeç", role: .cancel) {}
            } message: { i in Text("\(FullBackup.day(i.date)) yedeği. Şimdiki ayarların ve kayıtların yerine geçer.") }
            if FullBackup.hasBefore {
                Button("Geri yüklemeden önceki hale dön") { if FullBackup.undo() { done = true } }
            }
            if !note.isEmpty { Text(note).font(.footnote).foregroundColor(bad ? .orange : .gray) }
        } header: { Text("Tam yedek") } footer: {
            Text("Sayaçlar, favoriler, ayarlar, fotoğraflar, sağlık ve hava kayıtları tek dosyaya girer. iCloud Drive'a kaydedersen telefon değişse de kalır. İçinde konumların da var, başkasına gönderme."
                 + (FullBackup.last.map { "\nSon yedek: " + FullBackup.day($0) } ?? "\nHenüz yedek alınmadı."))
        }
        .alert("Geri yüklendi", isPresented: $done) { Button("Kapat") { exit(0) } } message: { Text("Uygulama şimdi kapanacak. Yeniden açınca her şey yerinde olur.") }
    }
}
