import SwiftUI

struct CardsView: View {
    @EnvironmentObject private var store: Store
    let courseId: String

    @State private var query = ""
    @State private var filter = "all"
    @State private var highFirst = false
    @State private var compact = false

    private var course: Course? { store.course(id: courseId) }
    private var marks: QuizMarks { store.marks(for: courseId) }
    private var doneSet: Set<String> { store.done[courseId] ?? [] }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filtered: [Card] {
        guard let c = course else { return [] }
        let m = marks
        var list = c.cards
        switch filter {
        case "todo":
            list = list.filter { !m.known.contains($0.name) && $0.priority != "跳过" }
        case "high":
            list = list.filter { $0.priority == "高" }
        case "gap":
            list = list.filter { $0.gap }
        case "wrong":
            list = list.filter { m.wrong.contains($0.name) }
        default:
            break
        }
        let q = trimmedQuery.lowercased()
        if !q.isEmpty {
            list = list.filter { card in
                let fields = [card.name, card.formula, card.condition, card.steps, card.pitfalls, card.source]
                return fields.contains { $0.lowercased().contains(q) }
            }
        }
        if highFirst {
            let indexed = list.enumerated()
            list = indexed.sorted { a, b in
                let ra = rank(a.element.priority)
                let rb = rank(b.element.priority)
                return ra == rb ? a.offset < b.offset : ra < rb
            }.map { $0.element }
        }
        return list
    }

    private func rank(_ p: String) -> Int {
        switch p {
        case "高": return 0
        case "中": return 1
        case "低": return 2
        default: return 3
        }
    }

    private func countFor(_ f: String) -> Int {
        guard let c = course else { return 0 }
        let m = marks
        switch f {
        case "todo": return c.cards.filter { !m.known.contains($0.name) && $0.priority != "跳过" }.count
        case "high": return c.cards.filter { $0.priority == "高" }.count
        case "gap": return c.cards.filter { $0.gap }.count
        case "wrong": return c.cards.filter { m.wrong.contains($0.name) }.count
        default: return c.cards.count
        }
    }

    var body: some View {
        ZStack {
            Color.pageBG.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip("全部 \(countFor("all"))", active: filter == "all") { filter = "all" }
                            chip("未过 \(countFor("todo"))", active: filter == "todo") { filter = "todo" }
                            chip("缺口 \(countFor("gap"))", active: filter == "gap") { filter = "gap" }
                            chip("重点 \(countFor("high"))", active: filter == "high") { filter = "high" }
                            chip("错题池 \(countFor("wrong"))", active: filter == "wrong") { filter = "wrong" }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.top, 8)

                    HStack(spacing: 8) {
                        chip("重点在前", active: highFirst) { highFirst.toggle() }
                        chip("考前速览（只看结论）", active: compact) { compact.toggle() }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)

                    Text(headerText)
                        .font(.system(size: 12))
                        .foregroundColor(.sub2)
                        .padding(.horizontal, 16)

                    if filtered.isEmpty {
                        Text("没有搜到匹配的考点")
                            .font(.system(size: 14))
                            .foregroundColor(.sub2)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filtered) { card in
                                CardRow(
                                    card: card,
                                    done: doneSet.contains(card.name),
                                    compact: compact,
                                    onToggle: { store.toggleDone(courseId: courseId, name: card.name) }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                    }
                }
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("考点清单")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "搜考点名 / 公式 / 条件 / 步骤 / 易错点 / 出处"
        )
    }

    private var headerText: String {
        if trimmedQuery.isEmpty {
            return "共 \(filtered.count) 条 · 点左侧圆圈标记「已过」"
        }
        return filtered.isEmpty
            ? "搜索「\(trimmedQuery)」没有找到匹配的考点"
            : "搜索「\(trimmedQuery)」找到 \(filtered.count) 条"
    }

    private func chip(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: active ? .semibold : .regular))
                .foregroundColor(active ? .white : .ink2)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? Color.brand : Color.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(Color.black.opacity(active ? 0.0 : 0.08), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
