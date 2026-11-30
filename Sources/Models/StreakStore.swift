import Foundation
import Combine
import UIKit
import CoreImage

// MARK: - 等级

struct Rank {
    let name: String
    let day: Int
}

/// 按累计天数升级的军衔阶梯
let rankTable: [Rank] = [
    Rank(name: "列兵", day: 0),
    Rank(name: "上等兵", day: 3),
    Rank(name: "下士", day: 5),
    Rank(name: "中士", day: 6),
    Rank(name: "上士", day: 8),
    Rank(name: "一级军士长", day: 10),
    Rank(name: "少尉", day: 15),
    Rank(name: "中尉", day: 21),
    Rank(name: "上尉", day: 30),
    Rank(name: "少校", day: 45),
    Rank(name: "中校", day: 60),
    Rank(name: "上校", day: 90),
    Rank(name: "少将", day: 120),
    Rank(name: "中将", day: 180),
    Rank(name: "上将", day: 270),
    Rank(name: "元帅", day: 365),
]

// MARK: - 记录

struct StreakRecord: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var start: Date
    var end: Date

    var seconds: Double { max(0, end.timeIntervalSince(start)) }
    var days: Int { Int(seconds / 86400) }
}

// MARK: - 计时器

/// 一个计时器 = 一个目标。每个都有自己的名字、颜色、开始时间和历史记录。
struct Tracker: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var title: String
    var accentIndex: Int
    var startDate: Date? = nil
    var records: [StreakRecord] = []

    init(id: String = UUID().uuidString,
         title: String = "禁欲",
         accentIndex: Int = 0,
         startDate: Date? = nil,
         records: [StreakRecord] = []) {
        self.id = id
        self.title = title
        self.accentIndex = accentIndex
        self.startDate = startDate
        self.records = records
    }
}

// MARK: - 全局设置

struct StreakSettings: Codable {
    var currentID: String = ""
    var reminderOn: Bool = false
    var reminderHour: Int = 22
    var reminderMinute: Int = 0
    var backgroundName: String? = nil
    var avatarName: String? = nil
}

struct AppState: Codable {
    var trackers: [Tracker] = []
    var settings = StreakSettings()
}

// MARK: - 存储

final class StreakStore: ObservableObject {
    @Published var trackers: [Tracker] = []
    @Published var settings = StreakSettings()
    @Published var now = Date()

    private var ticker: Timer?
    private var imageCache: [String: UIImage] = [:]
    private let docs: URL
    private let stateKey = "fugui.state.v1"

    init() {
        docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        load()
        startTicker()
    }

    deinit {
        ticker?.invalidate()
    }

    private func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.now = Date()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    // MARK: 读写

    private func load() {
        if let data = UserDefaults.standard.data(forKey: stateKey),
           let state = try? JSONDecoder().decode(AppState.self, from: data) {
            trackers = state.trackers
            settings = state.settings
        } else {
            migrateLegacy()
        }
        if trackers.isEmpty {
            trackers = [Tracker()]
        }
        if !trackers.contains(where: { $0.id == settings.currentID }) {
            settings.currentID = trackers.first?.id ?? ""
        }
    }

    /// 1.0 版是单计时器，把老数据转成一个计时器
    private func migrateLegacy() {
        let defaults = UserDefaults.standard
        var tracker = Tracker()
        if let data = defaults.data(forKey: "streak.settings.v1"),
           let old = try? JSONDecoder().decode(LegacySettings.self, from: data) {
            tracker.title = old.title ?? "禁欲"
            tracker.accentIndex = old.accentIndex ?? 0
            tracker.startDate = old.startDate
            settings.reminderOn = old.reminderOn ?? false
            settings.reminderHour = old.reminderHour ?? 22
            settings.reminderMinute = old.reminderMinute ?? 0
            settings.backgroundName = old.backgroundName
            settings.avatarName = old.avatarName
        }
        if let data = defaults.data(forKey: "streak.records.v1"),
           let old = try? JSONDecoder().decode([StreakRecord].self, from: data) {
            tracker.records = old.sorted { $0.end > $1.end }
        }
        trackers = [tracker]
        settings.currentID = tracker.id
        save()
    }

    func save() {
        if let data = try? JSONEncoder().encode(AppState(trackers: trackers,
                                                         settings: settings)) {
            UserDefaults.standard.set(data, forKey: stateKey)
        }
    }

    // MARK: 计时器管理

    var current: Tracker? {
        trackers.first { $0.id == settings.currentID } ?? trackers.first
    }

    var currentIndex: Int? {
        trackers.firstIndex { $0.id == (current?.id ?? "") }
    }

    func setCurrent(_ tracker: Tracker) {
        guard trackers.contains(where: { $0.id == tracker.id }) else { return }
        settings.currentID = tracker.id
        save()
    }

    func addTracker(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let tracker = Tracker(title: trimmed.isEmpty ? "新目标" : trimmed,
                              accentIndex: trackers.count % AccentPalette.colors.count)
        trackers.append(tracker)
        settings.currentID = tracker.id
        save()
    }

    func removeTracker(_ tracker: Tracker) {
        guard trackers.count > 1 else { return }
        trackers.removeAll { $0.id == tracker.id }
        if settings.currentID == tracker.id {
            settings.currentID = trackers.first?.id ?? ""
        }
        save()
    }

    func renameCurrent(_ title: String) {
        guard let index = currentIndex else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        trackers[index].title = trimmed.isEmpty ? trackers[index].title : trimmed
        save()
    }

    func setAccent(_ accentIndex: Int) {
        guard let index = currentIndex else { return }
        trackers[index].accentIndex = accentIndex
        save()
    }

    // MARK: 计时

    func elapsed(_ tracker: Tracker?) -> Double {
        guard let start = tracker?.startDate else { return 0 }
        return max(0, now.timeIntervalSince(start))
    }

    var elapsed: Double { elapsed(current) }

    var dayCount: Int { Int(elapsed / 86400) }
    var hourCount: Int { Int(elapsed / 3600) % 24 }
    var minuteCount: Int { Int(elapsed / 60) % 60 }
    var secondCount: Int { Int(elapsed) % 60 }
    var isRunning: Bool { current?.startDate != nil }

    func start() {
        guard let index = currentIndex else { return }
        trackers[index].startDate = Date()
        now = Date()
        save()
    }

    func stop() {
        guard let index = currentIndex, let start = trackers[index].startDate else { return }
        let end = Date()
        trackers[index].records.append(StreakRecord(start: start, end: end))
        trackers[index].records.sort { $0.end > $1.end }
        trackers[index].startDate = nil
        now = end
        save()
    }

    func restart() {
        stop()
        start()
    }

    func adjustStart(_ date: Date) {
        guard let index = currentIndex else { return }
        trackers[index].startDate = date
        now = Date()
        save()
    }

    func clearAll() {
        guard let index = currentIndex else { return }
        trackers[index].startDate = nil
        trackers[index].records = []
        save()
    }

    // MARK: 统计

    var bestSeconds: Double {
        var best = elapsed
        for r in current?.records ?? [] where r.seconds > best { best = r.seconds }
        return best
    }

    var totalSeconds: Double {
        var total = elapsed
        for r in current?.records ?? [] { total += r.seconds }
        return total
    }

    /// (当前等级, 下一等级, 到下一等级的进度 0~1)
    func rankState() -> (current: Rank, next: Rank?, progress: Double) {
        let d = elapsed / 86400
        var currentRank = rankTable[0]
        var next: Rank? = nil
        for r in rankTable {
            if d >= Double(r.day) {
                currentRank = r
            } else {
                next = r
                break
            }
        }
        guard let n = next else { return (currentRank, nil, 1) }
        let span = Double(n.day - currentRank.day)
        if span <= 0 { return (currentRank, n, 0) }
        let progress = (d - Double(currentRank.day)) / span
        return (currentRank, n, min(max(progress, 0), 1))
    }

    // MARK: 图片

    func imageURL(_ name: String) -> URL {
        return docs.appendingPathComponent(name)
    }

    func loadImage(_ name: String?) -> UIImage? {
        guard let n = name else { return nil }
        if let cached = imageCache[n] { return cached }
        guard let image = UIImage(contentsOfFile: imageURL(n).path) else { return nil }
        imageCache[n] = image
        return image
    }

    func saveImage(_ image: UIImage, name: String) {
        let maxSide: CGFloat = 900
        let w = image.size.width
        let h = image.size.height
        let scale = min(1, maxSide / max(w, h))
        let size = CGSize(width: w * scale, height: h * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let small = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        if let data = small.jpegData(compressionQuality: 0.88) {
            try? data.write(to: imageURL(name), options: .atomic)
            imageCache[name] = small
        }
    }

    func saveCustomImage(_ image: UIImage) {
        saveImage(image, name: "custom.jpg")
        guard let original = loadImage("custom.jpg"),
              let cg = original.cgImage else { return }
        let ci = CIImage(cgImage: cg)
        let blurred = ci.applyingFilter("CIGaussianBlur",
                                        parameters: [kCIInputRadiusKey: 24])
            .cropped(to: ci.extent)
        let context = CIContext()
        if let out = context.createCGImage(blurred, from: ci.extent) {
            let bg = UIImage(cgImage: out)
            if let data = bg.jpegData(compressionQuality: 0.85) {
                try? data.write(to: imageURL("custom_bg.jpg"), options: .atomic)
                imageCache["custom_bg.jpg"] = bg
            }
        }
        settings.backgroundName = "custom_bg.jpg"
        settings.avatarName = "custom.jpg"
        save()
    }

    func removeCustomImage() {
        for name in ["custom.jpg", "custom_bg.jpg"] {
            try? FileManager.default.removeItem(at: imageURL(name))
            imageCache.removeValue(forKey: name)
        }
        settings.backgroundName = nil
        settings.avatarName = nil
        save()
    }
}

/// 1.0 版的设置，只为迁移
private struct LegacySettings: Codable {
    var title: String?
    var accentIndex: Int?
    var startDate: Date?
    var reminderOn: Bool?
    var reminderHour: Int?
    var reminderMinute: Int?
    var backgroundName: String?
    var avatarName: String?
    var iconName: String?
}
