import SwiftUI

struct QuizView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let courseId: String

    private enum Phase {
        case setup, question, result
    }

    @State private var phase: Phase = .setup
    @State private var scope = "todo"
    @State private var shuffle = false
    @State private var deck: [Card] = []
    @State private var idx = 0
    @State private var revealed = false
    @State private var round: [String: String] = [:]
    @State private var notice = ""

    private var course: Course? { store.course(id: courseId) }
    private var marks: QuizMarks { store.marks(for: courseId) }

    private func cards(for scopeKey: String, marks m: QuizMarks) -> [Card] {
        guard let c = course else { return [] }
        switch scopeKey {
        case "high":
            return c.cards.filter { $0.priority == "高" }
        case "wrong":
            return c.cards.filter { m.wrong.contains($0.name) }
        case "todo":
            return c.cards.filter { !m.known.contains($0.name) && $0.priority != "跳过" }
        default:
            return c.cards
        }
    }

    var body: some View {
        ZStack {
            Color.pageBG.ignoresSafeArea()
            if course != nil {
                switch phase {
                case .setup:
                    setupView
                case .question:
                    if deck.indices.contains(idx) {
                        questionView(deck[idx])
                    } else {
                        setupView
                    }
                case .result:
                    resultView
                }
            } else {
                Text("课程不存在")
                    .font(.system(size: 16))
                    .foregroundColor(.sub2)
            }
        }
        .navigationTitle("自测背诵 · \(course?.name ?? "")")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - 设置页

    private var setupView: some View {
        let m = marks
        let todoN = cards(for: "todo", marks: m).count
        let highN = cards(for: "high", marks: m).count
        let wrongN = cards(for: "wrong", marks: m).count
        let allN = course?.cards.count ?? 0
        let selectedN: Int
        switch scope {
        case "high": selectedN = highN
        case "wrong": selectedN = wrongN
        case "todo": selectedN = todoN
        default: selectedN = allN
        }
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("怎么刷")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.ink2)
                Text("出一张考点名，先在心里回忆：公式 / 结论、适用条件、步骤、易错点，再点「显示答案」对照，然后老实自评「会了 / 模糊 / 不会」。模糊和不会的会进「错题池」，可以单独反复刷。标记和「已过」各自独立，不影响考点清单。")
                    .font(.system(size: 13))
                    .foregroundColor(.sub2)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Text("刷哪部分")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.ink2)
                    .padding(.top, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip("未掌握 \(todoN)", active: scope == "todo") { scope = "todo" }
                        chip("只刷重点 \(highN)", active: scope == "high") { scope = "high" }
                        chip("错题池 \(wrongN)", active: scope == "wrong") { scope = "wrong" }
                        chip("全部 \(allN)", active: scope == "all") { scope = "all" }
                    }
                }
                chip("打乱顺序", active: shuffle) { shuffle.toggle() }

                Text("已标记：会了 \(m.known.count) · 模糊 \(m.fuzzy.count) · 不会 \(m.unknown.count)")
                    .font(.system(size: 12))
                    .foregroundColor(.sub2)

                if !notice.isEmpty {
                    Text(notice)
                        .font(.system(size: 13))
                        .foregroundColor(.warnAmber)
                }

                Button {
                    startDeck(scope: scope, only: nil)
                } label: {
                    Text("开始自测（\(selectedN) 题）")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(selectedN > 0 ? Color.brand : Color.gray.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(selectedN == 0)
                .padding(.top, 6)
            }
            .padding(18)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - 答题页

    private func questionView(_ card: Card) -> some View {
        let knowN = round.values.filter { $0 == "known" }.count
        let fuzzyN = round.values.filter { $0 == "fuzzy" }.count
        let unkN = round.values.filter { $0 == "unknown" }.count
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("第 \(idx + 1) / \(deck.count) 题")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.ink2)
                Spacer()
                Text("会 \(knowN) · 模糊 \(fuzzyN) · 不会 \(unkN)")
                    .font(.system(size: 12))
                    .foregroundColor(.sub2)
                Button("重选范围") {
                    phase = .setup
                    notice = ""
                    round = [:]
                }
                .font(.system(size: 13))
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        PriorityPill(priority: card.priority)
                        if card.gap { GapPill() }
                        if let r = round[card.name] {
                            roundPill(r)
                        }
                        Spacer(minLength: 0)
                    }
                    Text(card.name)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.ink2)
                        .fixedSize(horizontal: false, vertical: true)

                    if !revealed {
                        Text("先自己回忆：公式/结论、适用条件、步骤、易错点各是什么？想好了再看答案。")
                            .font(.system(size: 13))
                            .foregroundColor(.sub2)
                    } else {
                        VStack(alignment: .leading, spacing: 7) {
                            FieldRow(label: "公式/结论", value: card.formula)
                            FieldRow(label: "适用条件", value: card.condition)
                            FieldRow(label: "步骤骨架", value: card.steps)
                            FieldRow(label: "易错点", value: card.pitfalls)
                        }
                        .padding(.top, 2)
                        Text(card.source.isEmpty ? "出处：材料未直接提到，属推断" : "出处：\(card.source)")
                            .font(.system(size: 12))
                            .foregroundColor(.sub2)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.black.opacity(0.05), lineWidth: 1))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }

            if !revealed {
                Button {
                    revealed = true
                } label: {
                    Text("显示答案")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.brand)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.top, 4)
            } else {
                VStack(spacing: 4) {
                    HStack(spacing: 8) {
                        rateButton("不会", color: .badRed) { rate("unknown") }
                        rateButton("模糊", color: .warnAmber) { rate("fuzzy") }
                        rateButton("会了", color: .okGreen) { rate("known") }
                    }
                    Button("跳过这题（不标记）") {
                        advance()
                    }
                    .font(.system(size: 13))
                    .foregroundColor(.sub2)
                    .padding(.vertical, 6)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
        }
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private func roundPill(_ r: String) -> some View {
        switch r {
        case "known":
            TagPill(text: "本轮：会了", bg: Color(red: 0.867, green: 0.953, blue: 0.894), fg: Color(red: 0.090, green: 0.408, blue: 0.227))
        case "fuzzy":
            TagPill(text: "本轮：模糊", bg: Color(red: 1.0, green: 0.945, blue: 0.8), fg: Color(red: 0.478, green: 0.357, blue: 0.0))
        case "unknown":
            TagPill(text: "本轮：不会", bg: Color(red: 1.0, green: 0.882, blue: 0.882), fg: Color(red: 0.702, green: 0.149, blue: 0.118))
        default:
            EmptyView()
        }
    }

    private func rateButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 结算页

    private var resultView: some View {
        let know = round.values.filter { $0 == "known" }.count
        let fuzzy = round.values.filter { $0 == "fuzzy" }.count
        let unk = round.values.filter { $0 == "unknown" }.count
        let again = round.filter { $0.value == "fuzzy" || $0.value == "unknown" }.map { $0.key }
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("本轮完成！")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.ink2)
                Text("会了 \(know) 题 · 模糊 \(fuzzy) 题 · 不会 \(unk) 题")
                    .font(.system(size: 16))
                    .foregroundColor(.ink2)
                Text(again.isEmpty ? "这一轮全部会了，很稳。可以换一组或打乱顺序再巩固一遍。" : "不会/模糊的 \(again.count) 题已进错题池，趁热再刷一轮效果最好。")
                    .font(.system(size: 13))
                    .foregroundColor(.sub2)
                    .lineSpacing(3)

                if !again.isEmpty {
                    Button {
                        startDeck(scope: scope, only: again)
                    } label: {
                        Text("只再刷模糊/不会的（\(again.count) 题）")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.brand)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }

                Button {
                    phase = .setup
                    round = [:]
                    notice = ""
                } label: {
                    Text("换一组重新开始")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.brand)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.brand.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button("返回考点清单") {
                    dismiss()
                }
                .font(.system(size: 14))
                .foregroundColor(.brand)
                .padding(.vertical, 4)
            }
            .padding(18)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 逻辑

    private func startDeck(scope scopeKey: String, only: [String]?) {
        guard let c = course else { return }
        let base: [Card]
        if let only = only {
            let set = Set(only)
            base = c.cards.filter { set.contains($0.name) }
        } else {
            base = cards(for: scopeKey, marks: marks)
        }
        if base.isEmpty {
            notice = "没有符合条件的考点：换个范围，或先做几题标记一下"
            phase = .setup
            return
        }
        notice = ""
        deck = shuffle ? base.shuffled() : base
        idx = 0
        revealed = false
        round = [:]
        phase = .question
    }

    private func advance() {
        if idx + 1 >= deck.count {
            phase = .result
        } else {
            idx += 1
            revealed = false
        }
    }

    private func rate(_ r: String) {
        guard deck.indices.contains(idx) else { return }
        let cur = deck[idx]
        store.rate(courseId: courseId, name: cur.name, rating: r)
        round[cur.name] = r
        advance()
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
                .overlay(Capsule().stroke(Color.black.opacity(active ? 0.0 : 0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
