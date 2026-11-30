import Foundation
import Combine
import UIKit
import CoreImage

// MARK: - 等级

struct Rank {
    let name: String
    let day: Int
}

/// 按累计天数升级，和 KinTimer 的军衔阶梯一个思路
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

// MARK: - 设置

struct StreakSettings: Codable {
    var title: String = "禁欲"
    var accentIndex: Int = 0
    var startDate: Date? = nil
    var reminderOn: Bool = false
    var reminderHour: Int = 22
    var reminderMinute: Int = 0
    var backgroundName: String? = nil
    var avatarName: String? = nil
    var iconName: String? = nil
}

// MARK: - 存储

final class StreakStore: ObservableObject {
    @Published var settings = StreakSettings()
    @Published var records: [StreakRecord] = []
    @Published var now = Date()

    private var ticker: Timer?
    private var imageCache: [String: UIImage] = [:]
    private let docs: URL
    private let settingsKey = "streak.settings.v1"
    private let recordsKey = "streak.records.v1"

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
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let s = try? JSONDecoder().decode(StreakSettings.self, from: data) {
            settings = s
        }
        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let list = try? JSONDecoder().decode([StreakRecord].self, from: data) {
            records = list.sorted { $0.end > $1.end }
        }
    }

    func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }

    // MARK: 计时

    var isRunning: Bool { settings.startDate != nil }

    var elapsed: Double {
        guard let start = settings.startDate else { return 0 }
        return max(0, now.timeIntervalSince(start))
    }

    var dayCount: Int { Int(elapsed / 86400) }
    var hourCount: Int { Int(elapsed / 3600) % 24 }
    var minuteCount: Int { Int(elapsed / 60) % 60 }
    var secondCount: Int { Int(elapsed) % 60 }

    func start() {
        settings.startDate = Date()
        now = Date()
        saveSettings()
    }

    /// 结束本次并记录
    func stop() {
        guard let start = settings.startDate else { return }
        let end = Date()
        records.append(StreakRecord(start: start, end: end))
        records.sort { $0.end > $1.end }
        settings.startDate = nil
        now = end
        saveSettings()
        saveRecords()
    }

    /// 重新开始：先记下这次，再立刻开新的
    func restart() {
        stop()
        start()
    }

    func adjustStart(_ date: Date) {
        settings.startDate = date
        now = Date()
        saveSettings()
    }

    func clearAll() {
        settings.startDate = nil
        records = []
        saveSettings()
        saveRecords()
    }

    // MARK: 统计

    var bestSeconds: Double {
        var best = elapsed
        for r in records where r.seconds > best { best = r.seconds }
        return best
    }

    var totalSeconds: Double {
        var total = elapsed
        for r in records { total += r.seconds }
        return total
    }

    /// (当前等级, 下一等级, 到下一等级的进度 0~1)
    func rankState() -> (current: Rank, next: Rank?, progress: Double) {
        let d = elapsed / 86400
        var current = rankTable[0]
        var next: Rank? = nil
        for r in rankTable {
            if d >= Double(r.day) {
                current = r
            } else {
                next = r
                break
            }
        }
        guard let n = next else { return (current, nil, 1) }
        let span = Double(n.day - current.day)
        if span <= 0 { return (current, n, 0) }
        let progress = (d - Double(current.day)) / span
        return (current, n, min(max(progress, 0), 1))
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

    /// 存图前先缩到 900 像素以内，避免每秒重绘时模糊运算太慢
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

    /// 存一张自定义图片：原图当头像，模糊版当背景（模糊只算一次，视图里不用再模糊）
    func saveCustomImage(_ image: UIImage) {
        saveImage(image, name: "custom.jpg")
        guard let original = loadImage("custom.jpg"),
              let cg = original.cgImage else { return }
        let ci = CIImage(cgImage: cg)
        let blurred = ci.applyingFilter("CIGaussianBlur",
                                        parameters: [kCIInputRadiusKey: 24])
            .cropped(to: ci.extent)
        let context = CIContext()
        var result: UIImage? = nil
        if let out = context.createCGImage(blurred, from: ci.extent) {
            result = UIImage(cgImage: out)
        }
        if let bg = result, let data = bg.jpegData(compressionQuality: 0.85) {
            try? data.write(to: imageURL("custom_bg.jpg"), options: .atomic)
            imageCache["custom_bg.jpg"] = bg
        }
        settings.backgroundName = "custom_bg.jpg"
        settings.avatarName = "custom.jpg"
        saveSettings()
    }

    func removeCustomImage() {
        for name in ["custom.jpg", "custom_bg.jpg"] {
            try? FileManager.default.removeItem(at: imageURL(name))
            imageCache.removeValue(forKey: name)
        }
        settings.backgroundName = nil
        settings.avatarName = nil
        saveSettings()
    }
}
