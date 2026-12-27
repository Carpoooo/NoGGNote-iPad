import Foundation
import Combine

enum BackupError: LocalizedError {
    case notJson
    case notBackup

    var errorDescription: String? {
        switch self {
        case .notJson:
            return "文件不是有效的 JSON（请确认选的是安卓版导出的 不寄笔记_备份_*.json）"
        case .notBackup:
            return "不是不寄笔记的整库备份（缺少 courses 或课程为空）"
        }
    }
}

/// iPad 复习端的本地数据：课程（原样保存安卓备份里的 JSON 字段）+ 已过勾选 + 自测标记。
/// 只读写本机文件，不联网；与安卓版通过整库备份 JSON 交换数据。
final class Store: ObservableObject {
    @Published private(set) var courseRaws: [[String: Any]] = []
    @Published private(set) var done: [String: Set<String>] = [:]
    @Published private(set) var quiz: [String: QuizMarks] = [:]

    private let fm = FileManager.default

    private var supportDir: URL {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("NoGGNote", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var storeURL: URL { supportDir.appendingPathComponent("store.json") }

    var documentsDir: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
    }

    init() {
        load()
    }

    // MARK: - 读取视图数据

    var courses: [Course] {
        courseRaws.compactMap { Course(raw: $0) }.sorted { $0.createdAt > $1.createdAt }
    }

    func course(id: String) -> Course? {
        courseRaws.compactMap { Course(raw: $0) }.first { $0.id == id }
    }

    func marks(for courseId: String) -> QuizMarks {
        quiz[courseId] ?? QuizMarks()
    }

    func isDone(courseId: String, name: String) -> Bool {
        done[courseId]?.contains(name) ?? false
    }

    // MARK: - 修改状态

    func toggleDone(courseId: String, name: String) {
        var set = done[courseId] ?? []
        if set.contains(name) {
            set.remove(name)
        } else {
            set.insert(name)
        }
        done[courseId] = set
        persist()
    }

    /// rating: known / fuzzy / unknown（空串表示清除该考点的自测标记）
    func rate(courseId: String, name: String, rating: String) {
        var m = quiz[courseId] ?? QuizMarks()
        m.known.remove(name)
        m.fuzzy.remove(name)
        m.unknown.remove(name)
        switch rating {
        case "known": m.known.insert(name)
        case "fuzzy": m.fuzzy.insert(name)
        case "unknown": m.unknown.insert(name)
        default: break
        }
        quiz[courseId] = m
        persist()
    }

    func deleteCourse(id: String) {
        courseRaws.removeAll { jsonString($0, "id") == id }
        done[id] = nil
        quiz[id] = nil
        persist()
    }

    // MARK: - 导入 / 导出（与安卓版 Export.buildBackup / restoreBackup 兼容）

    /// 导入安卓版（或本 App 之前导出）的整库备份。
    /// 课程按 id 合并（同 id 以备份为准，新 id 追加）；已过 / 自测标记按备份中非空的课程覆盖，其余保留。
    @discardableResult
    func importBackup(data: Data) throws -> String {
        let obj: Any
        do {
            obj = try JSONSerialization.jsonObject(with: data, options: [])
        } catch {
            throw BackupError.notJson
        }
        guard let root = obj as? [String: Any] else { throw BackupError.notBackup }
        guard root["courses"] != nil else { throw BackupError.notBackup }
        let incoming = jsonDictList(root["courses"]).filter {
            !jsonString($0, "id").isEmpty && !jsonString($0, "name").isEmpty
        }
        guard !incoming.isEmpty else { throw BackupError.notBackup }

        var order: [String] = courseRaws.compactMap { raw -> String? in
            let id = jsonString(raw, "id")
            return id.isEmpty ? nil : id
        }
        var map: [String: [String: Any]] = [:]
        for c in courseRaws {
            let id = jsonString(c, "id")
            if !id.isEmpty { map[id] = c }
        }
        var added = 0
        for c in incoming {
            let id = jsonString(c, "id")
            if map[id] == nil {
                order.append(id)
                added += 1
            }
            map[id] = c
        }
        courseRaws = order.compactMap { map[$0] }

        if let doneObj = root["done"] as? [String: Any] {
            for (courseId, v) in doneObj {
                let set = Set(jsonStringList(v))
                if !set.isEmpty {
                    done[courseId] = set
                } else if done[courseId] == nil {
                    done[courseId] = []
                }
            }
        }
        if let quizObj = root["quiz"] as? [String: Any] {
            for (courseId, v) in quizObj {
                guard let o = v as? [String: Any] else { continue }
                let m = QuizMarks(
                    known: Set(jsonStringList(o["known"])),
                    fuzzy: Set(jsonStringList(o["fuzzy"])),
                    unknown: Set(jsonStringList(o["unknown"]))
                )
                if !m.isEmpty { quiz[courseId] = m }
            }
        }
        persist()
        return "已导入 \(incoming.count) 门课程（新增 \(added) 门），并合并已过勾选与自测标记。"
    }

    /// 导出整库备份 JSON 到 Documents（可在「文件」App → 我的 iPad → 不寄笔记 里找到）；
    /// 不含 API Key，也不含录音音频。发给安卓手机后可在 设置 → 数据与备份 → 从备份恢复。
    func exportBackup() throws -> URL {
        var root: [String: Any] = [:]
        root["app"] = "NoGGNote"
        root["version"] = 1
        root["exportedAt"] = Int(Date().timeIntervalSince1970 * 1000)
        root["courses"] = courseRaws
        var d: [String: Any] = [:]
        for (k, v) in done where !v.isEmpty {
            d[k] = Array(v)
        }
        root["done"] = d
        var q: [String: Any] = [:]
        for (k, m) in quiz where !m.isEmpty {
            q[k] = [
                "known": Array(m.known),
                "fuzzy": Array(m.fuzzy),
                "unknown": Array(m.unknown)
            ]
        }
        root["quiz"] = q

        let data = try JSONSerialization.data(withJSONObject: root, options: [])
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd_HHmm"
        df.locale = Locale(identifier: "en_US_POSIX")
        let url = documentsDir.appendingPathComponent("不寄笔记_备份_\(df.string(from: Date())).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - 本地持久化

    private func load() {
        guard let data = try? Data(contentsOf: storeURL),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let root = obj as? [String: Any] else { return }
        courseRaws = jsonDictList(root["courses"]).filter {
            !jsonString($0, "id").isEmpty && !jsonString($0, "name").isEmpty
        }
        done = [:]
        if let d = root["done"] as? [String: Any] {
            for (k, v) in d {
                let set = Set(jsonStringList(v))
                if !set.isEmpty { done[k] = set }
            }
        }
        quiz = [:]
        if let q = root["quiz"] as? [String: Any] {
            for (k, v) in q {
                guard let o = v as? [String: Any] else { continue }
                let m = QuizMarks(
                    known: Set(jsonStringList(o["known"])),
                    fuzzy: Set(jsonStringList(o["fuzzy"])),
                    unknown: Set(jsonStringList(o["unknown"]))
                )
                if !m.isEmpty { quiz[k] = m }
            }
        }
    }

    private func persist() {
        var root: [String: Any] = [:]
        root["app"] = "NoGGNote"
        root["version"] = 1
        root["exportedAt"] = Int(Date().timeIntervalSince1970 * 1000)
        root["courses"] = courseRaws
        var d: [String: Any] = [:]
        for (k, v) in done where !v.isEmpty { d[k] = Array(v) }
        root["done"] = d
        var q: [String: Any] = [:]
        for (k, m) in quiz where !m.isEmpty {
            q[k] = ["known": Array(m.known), "fuzzy": Array(m.fuzzy), "unknown": Array(m.unknown)]
        }
        root["quiz"] = q
        if let data = try? JSONSerialization.data(withJSONObject: root, options: []) {
            try? data.write(to: storeURL, options: .atomic)
        }
    }
}
