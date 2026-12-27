import SwiftUI
import UIKit

// MARK: - 配色（与安卓版同一套）
extension Color {
    static let ink2 = Color(red: 0.106, green: 0.122, blue: 0.153)      // #1B1F27
    static let sub2 = Color(red: 0.502, green: 0.525, blue: 0.584)      // #808695
    static let brand = Color(red: 0.169, green: 0.357, blue: 0.890)     // #2B5BE3
    static let pageBG = Color(red: 0.961, green: 0.965, blue: 0.980)    // #F5F6FA
    static let okGreen = Color(red: 0.180, green: 0.490, blue: 0.196)   // #2E7D32
    static let warnAmber = Color(red: 0.851, green: 0.467, blue: 0.024) // #D97706
    static let badRed = Color(red: 0.776, green: 0.157, blue: 0.157)    // #C62828
}

// MARK: - 小标签

struct TagPill: View {
    let text: String
    let bg: Color
    let fg: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(bg)
            .clipShape(Capsule())
    }
}

struct PriorityPill: View {
    let priority: String

    var body: some View {
        switch priority {
        case "高":
            TagPill(text: "重点", bg: Color(red: 1.0, green: 0.882, blue: 0.882), fg: Color(red: 0.702, green: 0.149, blue: 0.118))
        case "中":
            TagPill(text: "中", bg: Color(red: 1.0, green: 0.945, blue: 0.8), fg: Color(red: 0.478, green: 0.357, blue: 0.0))
        case "低":
            TagPill(text: "低", bg: Color(red: 0.925, green: 0.925, blue: 0.925), fg: Color(red: 0.333, green: 0.333, blue: 0.333))
        default:
            TagPill(text: "跳过", bg: Color(red: 0.89, green: 0.89, blue: 0.89), fg: Color(red: 0.533, green: 0.533, blue: 0.533))
        }
    }
}

struct GapPill: View {
    var body: some View {
        TagPill(text: "缺口", bg: Color(red: 1.0, green: 0.906, blue: 0.839), fg: Color(red: 0.604, green: 0.290, blue: 0.0))
    }
}

struct OriginPill: View {
    let origin: String

    var body: some View {
        if origin == "材料" {
            TagPill(text: "材料原文", bg: Color(red: 0.898, green: 0.936, blue: 1.0), fg: Color(red: 0.118, green: 0.306, blue: 0.627))
        } else {
            TagPill(text: "通用补充", bg: Color(red: 0.933, green: 0.933, blue: 0.953), fg: Color(red: 0.333, green: 0.345, blue: 0.420))
        }
    }
}

// MARK: - 卡片字段行

struct FieldRow: View {
    let label: String
    let value: String

    var body: some View {
        if !value.isEmpty {
            HStack(alignment: .top, spacing: 8) {
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.sub2)
                    .frame(width: 62, alignment: .leading)
                    .padding(.top, 1)
                Text(value)
                    .font(.system(size: 14))
                    .foregroundColor(.ink2)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - 考点清单里的卡片

struct CardRow: View {
    let card: Card
    let done: Bool
    let compact: Bool
    let onToggle: () -> Void

    private var quickPreview: String {
        if !card.formula.isEmpty { return card.formula }
        if !card.condition.isEmpty { return card.condition }
        if !card.steps.isEmpty { return card.steps }
        return card.pitfalls
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Button(action: onToggle) {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 23))
                        .foregroundColor(done ? .okGreen : Color.sub2.opacity(0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(done ? "取消已过" : "标记为已过")

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        PriorityPill(priority: card.priority)
                        if card.gap { GapPill() }
                        OriginPill(origin: card.origin)
                        Spacer(minLength: 0)
                    }
                    Text(card.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if compact {
                if !quickPreview.isEmpty {
                    Text(quickPreview)
                        .font(.system(size: 14))
                        .foregroundColor(.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 33)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    FieldRow(label: "公式/结论", value: card.formula)
                    FieldRow(label: "适用条件", value: card.condition)
                    FieldRow(label: "步骤骨架", value: card.steps)
                    FieldRow(label: "易错点", value: card.pitfalls)
                }
                .padding(.leading, 33)
                if !card.source.isEmpty {
                    Text("出处：\(card.source)")
                        .font(.system(size: 12))
                        .foregroundColor(.sub2)
                        .padding(.leading, 33)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .opacity(done ? 0.58 : 1.0)
    }
}

// MARK: - 系统分享面板（AirDrop / 微信 / 存储到“文件”）

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
