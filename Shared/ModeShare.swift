import AppIntents
import Foundation
import Network
import SwiftUI
import UIKit

/// Kadranlarım, Modlar ve Vardiya widget'larının uygulamayla ortak parçası. Yönetici: Ali Kıyak

// MARK: kadranlar
/// Widget'taki dört kadranın kısa bilgisi. Resimler sığmadığı için telefonun içinden (127.0.0.1) ayrıca alınır
struct FaceShelf: Equatable {
    var version: UInt32 = 0, port: UInt16 = 0, now = -1, sending = -1
    var faces: [(id: Int, name: String)] = []
    static func == (a: FaceShelf, b: FaceShelf) -> Bool { a.packed == b.packed }
    var packed: String {
        func make(_ n: Int) -> String {
            ([String(version, radix: 36), String(port, radix: 36), String(now), String(sending)] + faces.map { "\($0.id)~" + String($0.name.replacingOccurrences(of: "|", with: " ").replacingOccurrences(of: "~", with: " ").prefix(n)) }).joined(separator: "|")
        }
        for n in stride(from: 16, through: 1, by: -1) { let s = make(n); if s.utf8.count <= 118 { return s } }
        return make(0)
    }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count >= 4, let v = UInt32(p[0], radix: 36), let o = UInt16(p[1], radix: 36) else { return nil }
        version = v; port = o; now = Int(p[2]) ?? -1; sending = Int(p[3]) ?? -1
        faces = p.dropFirst(4).compactMap { x in
            guard let i = x.firstIndex(of: "~"), let id = Int(x[..<i]) else { return nil }
            return (id, String(x[x.index(after: i)...]))
        }
    }
}

/// Uygulama dinler, widget bağlanır: önce 4 baytlık sürüm gelir, doğruysa resimler [uzunluk][jpg] diye arka arkaya gider.
/// Yalnız telefonun kendi içinde çalışır, dışarıya açık değildir
final class FaceDoor {
    private var door: NWListener?
    private let q = DispatchQueue(label: "kadran.kapi")
    private var version: UInt32 = 0, pics: [Data] = []
    var served: ((UInt32) -> Void)?
    static func num(_ v: UInt32) -> Data { Data([UInt8(v >> 24 & 255), UInt8(v >> 16 & 255), UInt8(v >> 8 & 255), UInt8(v & 255)]) }
    static func num(_ d: Data) -> UInt32 { d.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) } }

    func open(_ v: UInt32, _ p: [Data], _ ready: @escaping (UInt16) -> Void) {
        q.async {
            self.version = v; self.pics = p
            if let d = self.door, let port = d.port, d.state == .ready { ready(port.rawValue); return }
            self.door?.cancel()
            let par = NWParameters.tcp
            par.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
            guard let l = try? NWListener(using: par) else { ready(0); return }
            self.door = l
            l.newConnectionHandler = { [weak self] c in self?.serve(c) }
            var told = false
            l.stateUpdateHandler = { s in
                switch s {
                case .ready: if !told { told = true; ready(l.port?.rawValue ?? 0) }
                case .failed, .cancelled: if !told { told = true; ready(0) }
                default: break
                }
            }
            l.start(queue: self.q)
        }
    }
    func close() { q.async { self.door?.cancel(); self.door = nil } }
    private func serve(_ c: NWConnection) {
        c.start(queue: q)
        c.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] d, _, _, _ in
            guard let self = self, let d = d, d.count == 4, FaceDoor.num(d) == self.version else { c.cancel(); return }
            var out = Data([UInt8(self.pics.count)])
            for p in self.pics { out += FaceDoor.num(UInt32(p.count)) + p }
            let v = self.version
            c.send(content: out, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { e in
                if e == nil { self.served?(v) }
                self.q.asyncAfter(deadline: .now() + 2) { c.cancel() }
            })
        }
    }

    /// Widget'ın okuması; 4 saniyede gelmezse nil
    static func fetch(_ s: FaceShelf) async -> [Data]? {
        guard s.port > 0, let port = NWEndpoint.Port(rawValue: s.port) else { return nil }
        let q = DispatchQueue(label: "kadran.kapi.oku"), c = NWConnection(host: .ipv4(.loopback), port: port, using: .tcp)
        return await withCheckedContinuation { (k: CheckedContinuation<[Data]?, Never>) in
            var got = Data(), over = false
            func end(_ r: [Data]?) { if !over { over = true; c.cancel(); k.resume(returning: r) } }
            func split() -> [Data]? {
                guard let n = got.first else { return nil }
                var i = 1, o: [Data] = []
                for _ in 0..<Int(n) {
                    guard i + 4 <= got.count else { return nil }
                    let l = Int(num(got.subdata(in: i..<(i + 4)))); i += 4
                    guard l < 400_000, i + l <= got.count else { return nil }
                    o.append(got.subdata(in: i..<(i + l))); i += l
                }
                return o
            }
            func read() {
                c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { d, _, done, e in
                    if let d = d { got.append(d) }
                    if let r = split() { end(r) } else if done || e != nil { end(nil) } else { read() }
                }
            }
            c.stateUpdateHandler = { st in
                switch st {
                case .ready: c.send(content: num(s.version), completion: .contentProcessed { e in if e != nil { end(nil) } }); read()
                case .failed, .waiting: end(nil)
                default: break
                }
            }
            c.start(queue: q)
            q.asyncAfter(deadline: .now() + 4) { end(nil) }
        }
    }
}

extension TimerLink {
    static let shelf = TimerLink("raf"), modes = TimerLink("modlar"), shift = TimerLink("vardiya")
}

// MARK: modlar
struct ModeState: Equatable {
    var parked: Date?, work = false, sleep: Date?
    /// Basılıp henüz bitmemiş iş: car, sleep ya da boş
    var busy = "", note = ""
    var packed: String {
        func t(_ d: Date?) -> String { d.map { String(Int($0.timeIntervalSince1970)) } ?? "" }
        return [t(parked), work ? "1" : "0", t(sleep), busy, String(note.replacingOccurrences(of: "|", with: " ").prefix(30))].joined(separator: "|")
    }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count == 5 else { return nil }
        func t(_ x: String) -> Date? { Double(x).map { Date(timeIntervalSince1970: $0) } }
        parked = t(p[0]); work = p[1] == "1"; sleep = t(p[2]); busy = p[3]; note = p[4]
    }
}

// MARK: vardiya
/// Süren ve sıradaki vardiya
struct ShiftSpan: Equatable {
    var name = "", start = Date.distantPast, end = Date.distantPast
    static func pack(_ a: [ShiftSpan]) -> String {
        a.prefix(2).map { "\($0.name.replacingOccurrences(of: "|", with: " ").replacingOccurrences(of: "~", with: " ").prefix(9))~\(Int($0.start.timeIntervalSince1970))~\(Int($0.end.timeIntervalSince1970))" }.joined(separator: "|")
    }
    static func unpack(_ s: String) -> [ShiftSpan] {
        s.components(separatedBy: "|").compactMap { x in
            let p = x.components(separatedBy: "~")
            guard p.count == 3, let a = Double(p[1]), let b = Double(p[2]) else { return nil }
            return ShiftSpan(name: p[0], start: Date(timeIntervalSince1970: a), end: Date(timeIntervalSince1970: b))
        }
    }
    /// "3 sa 20 dk"
    static func left(_ end: Date, _ now: Date) -> String {
        let m = max(0, Int(ceil(end.timeIntervalSince(now) / 60)))
        return m >= 60 ? "\(m / 60) sa" + (m % 60 > 0 ? " \(m % 60) dk" : "") : "\(m) dk"
    }
}

// MARK: düğmeler
enum ModeHook {
    static var face: ((Int) -> Void)?
    static var mode: ((String) async -> Void)?
    /// iOS uygulamayı yeni başlattıysa bağlanması beklenir
    static func ready() async { for _ in 0..<30 { if mode != nil { return }; try? await Task.sleep(nanoseconds: 100_000_000) } }
}

@available(iOS 17.0, *)
struct FaceGoIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Kadranı saate gönder"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Kadran") var face: Int
    init() { face = -1 }
    init(face: Int) { self.face = face }
    @MainActor func perform() async throws -> some IntentResult { await ModeHook.ready(); ModeHook.face?(face); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}
@available(iOS 17.0, *)
struct ModeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Mod"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Mod") var mode: String
    init() { mode = "" }
    init(mode: String) { self.mode = mode }
    @MainActor func perform() async throws -> some IntentResult { await ModeHook.ready(); await ModeHook.mode?(mode); return .result() }
}

// MARK: görünüşler
@available(iOS 17.0, *)
struct ShelfView: View {
    var s: FaceShelf, pics: [Int: UIImage]
    var body: some View {
        if s.faces.isEmpty { Text("Uygulamayı bir kez aç, kadranların buraya gelir.").font(.system(size: 14)).foregroundColor(TimerLook.gray).multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity) }
        else { HStack(spacing: 9) { ForEach(s.faces.indices, id: \.self) { i in cell(s.faces[i]) } }.frame(maxWidth: .infinity, maxHeight: .infinity) }
    }
    private func cell(_ f: (id: Int, name: String)) -> some View {
        let on = s.now == f.id && s.sending < 0, go = s.sending == f.id
        return Button(intent: FaceGoIntent(face: f.id)) {
            VStack(spacing: 6) {
                ZStack {
                    Color(white: 0.12)
                    if let p = pics[f.id] { Image(uiImage: p).resizable().aspectRatio(contentMode: .fill) } else { Image(systemName: "applewatch").font(.system(size: 22)).foregroundColor(TimerLook.gray) }
                }
                .aspectRatio(410.0 / 502, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).stroke(on || go ? Color(red: 0.48, green: 0.38, blue: 1) : Color(white: 0.2), lineWidth: on || go ? 2.5 : 1))
                Text(go ? "Gidiyor…" : on ? "Saatte" : f.name).font(.system(size: 11, weight: on || go ? .semibold : .regular)).foregroundColor(on || go ? .white : TimerLook.gray).lineLimit(1).minimumScaleFactor(0.7)
            }.frame(maxWidth: 84)
        }.buttonStyle(.plain)
    }
}

@available(iOS 17.0, *)
struct ModesView: View {
    var s: ModeState, now: Date
    var body: some View {
        let sleep = s.sleep.map { $0 > now } ?? false
        HStack(spacing: 10) {
            cell("car", "Araba", "car.fill", Color(red: 0.3, green: 0.64, blue: 1), false, s.busy == "car" ? "Kaydediliyor…" : s.busy == "carbad" ? "Konum yok" : s.parked.map { "Park " + TimerLook.hm($0) } ?? "Park yeri")
            cell("work", "İş", "briefcase.fill", Color(red: 1, green: 0.7, blue: 0.25), s.work, s.note.isEmpty ? (s.work ? "Sayaç açık" : "Vardiya sayacı") : s.note)
            cell("sleep", "Uyku", "moon.fill", Color(red: 0.65, green: 0.55, blue: 1), sleep, sleep ? TimerLook.hm(s.sleep!) + "'e kadar" : "Kapalı")
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func cell(_ k: String, _ t: String, _ icon: String, _ c: Color, _ on: Bool, _ sub: String) -> some View {
        Button(intent: ModeIntent(mode: k)) {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 25)).foregroundColor(on ? .black : c).frame(height: 30)
                Text(t).font(.system(size: 16, weight: .semibold)).foregroundColor(on ? .black : .white)
                Text(sub).font(.system(size: 11)).foregroundColor(on ? .black.opacity(0.7) : TimerLook.gray).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity).background(RoundedRectangle(cornerRadius: 20).fill(on ? c : Color(white: 0.12)))
        }.buttonStyle(.plain)
    }
}

struct ShiftHomeView: View {
    var list: [ShiftSpan], now: Date
    static let orange = Color(red: 1, green: 0.7, blue: 0.25)
    static func day(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "EEE HH:mm"; return f.string(from: d) }
    var body: some View {
        VStack(spacing: 8) {
            if let s = list.first(where: { $0.start <= now && $0.end > now }) {
                Text("Çıkışa").font(.system(size: 14, weight: .semibold)).foregroundColor(Self.orange)
                Text(ShiftSpan.left(s.end, now)).font(.system(size: 25, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6)
                Text("Bitiş " + TimerLook.hm(s.end)).font(.system(size: 13)).foregroundColor(TimerLook.gray)
            } else if let s = list.first(where: { $0.start > now }) {
                Text("Sıradaki vardiya").font(.system(size: 13, weight: .medium)).foregroundColor(TimerLook.gray)
                Text(s.name).font(.system(size: 21, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6)
                Text(Self.day(s.start)).font(.system(size: 14)).foregroundColor(Self.orange)
            } else {
                Image(systemName: "briefcase.fill").font(.system(size: 24)).foregroundColor(Self.orange)
                Text("Uygulamada giriş ve çıkış saatini yaz").font(.system(size: 13)).foregroundColor(TimerLook.gray).multilineTextAlignment(.center)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
