import Foundation

// MARK: - JSON 小工具（与安卓版 NoGGNote 的备份格式逐字段兼容）

func jsonString(_ d: [String: Any], _ key: String) -> String {
    if let s = d[key] as? String { return s }
    if let n = d[key] as? NSNumber { return n.stringValue }
    return ""
}

func jsonBool(_ d: [String: Any], _ key: String) -> Bool {
    if let b = d[key] as? Bool { return b }
    if let n = d[key] as? NSNumber { return n.boolValue }
    return false
}

func jsonDictList(_ any: Any?) -> [[String: Any]] {
    guard let arr = any as? [Any] else { return [] }
    return arr.compactMap { $0 as? [String: Any] }
}

func jsonStringList(_ any: Any?) -> [String] {
    guard let arr = any as? [Any] else { return [] }
    return arr.compactMap { $0 as? String }.filter { !$0.isEmpty }
}

// MARK: - 数据模型

/// 一条考点卡片，字段与安卓版 Card 对应。
struct Card: Identifiable, Equatable {
    let name: String
    let priority: String
    let formula: String
    let condition: String
    let steps: String
    let pitfalls: String
    let source: String
    let origin: String
    let gap: Bool

    var id: String { name }

    init?(dict: [String: Any]) {
        let n = jsonString(dict, "name").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return nil }
        name = n
        let p = jsonString(dict, "priority")
        priority = p.isEmpty ? "中" : p
        formula = jsonString(dict, "formula")
        condition = jsonString(dict, "condition")
        steps = jsonString(dict, "steps")
        pitfalls = jsonString(dict, "pitfalls")
        source = jsonString(dict, "source")
        origin = jsonString(dict, "origin").contains("材料") ? "材料" : "通用"
        gap = jsonBool(dict, "gap")
    }
}

struct Point: Identifiable {
    let name: String
    let priority: String
    let note: String
    let source: String

    var id: String { name }

    init?(dict: [String: Any]) {
        let n = jsonString(dict, "name").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return nil }
        name = n
        let p = jsonString(dict, "priority")
        priority = p.isEmpty ? "中" : p
        note = jsonString(dict, "note")
        source = jsonString(dict, "source")
    }
}

/// 课程。raw 保留安卓 backup JSON 的原始字段（ppt / bank / clips / rawTranscript 等），导出备份时原样写回。
struct Course: Identifiable {
    let id: String
    let name: String
    let scope: String
    let teacher: String
    let cards: [Card]
    let videoTopics: [String]
    let materialPoints: [Point]
    let transcript: String
    let clipsCount: Int
    let createdAt: Double
    let raw: [String: Any]

    init?(raw: [String: Any]) {
        let cid = jsonString(raw, "id")
        let cname = jsonString(raw, "name")
        guard !cid.isEmpty, !cname.isEmpty else { return nil }
        id = cid
        name = cname
        scope = jsonString(raw, "scope")
        teacher = jsonString(raw, "teacher")
        cards = jsonDictList(raw["cards"]).compactMap { Card(dict: $0) }
        videoTopics = jsonStringList(raw["videoTopics"])
        materialPoints = jsonDictList(raw["materialPoints"]).compactMap { Point(dict: $0) }
        transcript = jsonString(raw, "transcript")
        clipsCount = (raw["clips"] as? [Any])?.count ?? 0
        if let n = raw["created"] as? NSNumber {
            createdAt = n.doubleValue
        } else {
            createdAt = 0
        }
        self.raw = raw
    }

    var highCount: Int { cards.filter { $0.priority == "高" }.count }
    var midCount: Int { cards.filter { $0.priority == "中" }.count }
    var lowCount: Int { cards.filter { $0.priority == "低" }.count }
    var skipCount: Int { cards.filter { $0.priority == "跳过" }.count }
    var gapCount: Int { cards.filter { $0.gap }.count }
}

/// 自测标记：会了 / 模糊 / 不会，按课程分别保存。
struct QuizMarks: Equatable {
    var known: Set<String> = []
    var fuzzy: Set<String> = []
    var unknown: Set<String> = []

    var wrong: Set<String> { fuzzy.union(unknown) }
    var isEmpty: Bool { known.isEmpty && fuzzy.isEmpty && unknown.isEmpty }
}

// MARK: - 导出本课复习资料（.txt，Markdown 排版，与安卓版结构一致）

enum ExportText {
    static func markdown(course: Course) -> String {
        var sb = "# \(course.name) · 复习资料\n\n"
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm"
        df.locale = Locale(identifier: "zh_CN")
        sb += "导出时间：\(df.string(from: Date()))"
        if !course.scope.isEmpty {
            sb += "　考试范围：\(course.scope.replacingOccurrences(of: "\n", with: " "))"
        }
        sb += "\n\n"

        if course.cards.isEmpty {
            sb += "（还没有生成复习讲义）\n\n"
        } else {
            sb += "## 考点讲义（共 \(course.cards.count) 条）\n\n"
            let groups: [(String, String)] = [
                ("重点（必看）", "高"),
                ("中优先", "中"),
                ("低优先", "低"),
                ("跳过（不考）", "跳过")
            ]
            for (title, pr) in groups {
                let list = course.cards.filter { $0.priority == pr }
                if list.isEmpty { continue }
                sb += "### \(title)（\(list.count)）\n\n"
                for (i, c) in list.enumerated() {
                    sb += "#### \(i + 1). \(c.name)"
                    var tags: [String] = []
                    if c.gap { tags.append("缺口") }
                    tags.append(c.origin == "材料" ? "材料原文" : "通用补充")
                    sb += " [\(tags.joined(separator: " / "))]\n\n"
                    if !c.formula.isEmpty { sb += "- **公式 / 结论**：\(c.formula)\n" }
                    if !c.condition.isEmpty { sb += "- **适用条件**：\(c.condition)\n" }
                    if !c.steps.isEmpty { sb += "- **步骤骨架**：\(c.steps)\n" }
                    if !c.pitfalls.isEmpty { sb += "- **易错点**：\(c.pitfalls)\n" }
                    if !c.source.isEmpty { sb += "- **出处**：\(c.source)\n" }
                    sb += "\n"
                }
            }
        }

        if !course.videoTopics.isEmpty {
            sb += "## 速成课讲到的考点（\(course.videoTopics.count)）\n\n"
            for t in course.videoTopics { sb += "- \(t)\n" }
            sb += "\n"
        }
        if !course.transcript.isEmpty {
            sb += "## 速成课转写正文（\(course.transcript.count) 字）\n\n"
            sb += course.transcript.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
        }
        return sb
    }
}
