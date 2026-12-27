import SwiftUI

struct CourseView: View {
    @EnvironmentObject private var store: Store
    let courseId: String

    @State private var shareItem: ShareItem?
    @State private var alertText: String?

    private var course: Course? { store.course(id: courseId) }

    var body: some View {
        ZStack {
            Color.pageBG.ignoresSafeArea()
            if let c = course {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        header(c)
                        stats(c)
                        NavigationLink {
                            CardsView(courseId: courseId)
                        } label: {
                            navRow(
                                icon: "list.bullet.rectangle",
                                title: "考点清单",
                                subtitle: "搜索 / 筛选 / 重点在前 / 考前速览（共 \(c.cards.count) 条）"
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            QuizView(courseId: courseId)
                        } label: {
                            navRow(
                                icon: "brain",
                                title: "自测背诵",
                                subtitle: "先回忆再看答案，自评 会了 / 模糊 / 不会，错题进错题池"
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            exportCourse(c)
                        } label: {
                            navRow(
                                icon: "square.and.arrow.up",
                                title: "导出本课复习资料（.txt）",
                                subtitle: "按高 / 中 / 低 / 跳过分组，含考点讲义、速成课考点与转写正文",
                                showChevron: false
                            )
                        }
                        .buttonStyle(.plain)

                        Text("学习进度（已过勾选、自测标记）保存在 iPad；回到首页点「导出备份」，把备份发回安卓版恢复即可同步。")
                            .font(.system(size: 12))
                            .foregroundColor(.sub2)
                            .padding(.top, 4)
                    }
                    .padding(16)
                    .frame(maxWidth: 820)
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 10) {
                    Text("课程不存在")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.sub2)
                    Text("可能已经删除，或备份被重新导入覆盖。")
                        .font(.system(size: 13))
                        .foregroundColor(.sub2)
                }
            }
        }
        .navigationTitle(course?.name ?? "课程")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .alert("提示", isPresented: Binding(get: { alertText != nil }, set: { if !$0 { alertText = nil } })) {
            Button("好", role: .cancel) {}
        } message: {
            Text(alertText ?? "")
        }
    }

    private func header(_ c: Course) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(c.name)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.ink2)
            if !c.scope.isEmpty {
                Text("考试范围：\(c.scope.replacingOccurrences(of: "\n", with: " "))")
                    .font(.system(size: 12))
                    .foregroundColor(.sub2)
                    .lineLimit(2)
            }
            if !c.teacher.isEmpty {
                Text("老师原话：\(c.teacher.replacingOccurrences(of: "\n", with: " "))")
                    .font(.system(size: 12))
                    .foregroundColor(.sub2)
                    .lineLimit(2)
            }
        }
    }

    private func stats(_ c: Course) -> some View {
        let items: [(String, String, Color)] = [
            ("卡片", "\(c.cards.count)", .ink2),
            ("重点", "\(c.highCount)", .badRed),
            ("缺口", "\(c.gapCount)", .warnAmber),
            ("转写", "\(c.transcript.count) 字", .ink2),
            ("速成课考点", "\(c.videoTopics.count)", .ink2),
            ("录音", "\(c.clipsCount) 段", .ink2)
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(items.indices, id: \.self) { i in
                let it = items[i]
                VStack(alignment: .leading, spacing: 4) {
                    Text(it.1)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(it.2)
                    Text(it.0)
                        .font(.system(size: 11))
                        .foregroundColor(.sub2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black.opacity(0.05), lineWidth: 1))
            }
        }
    }

    private func navRow(icon: String, title: String, subtitle: String, showChevron: Bool = true) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.brand)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.ink2)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.sub2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.sub2.opacity(0.7))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.black.opacity(0.05), lineWidth: 1))
    }

    private func exportCourse(_ c: Course) {
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd_HHmm"
        df.locale = Locale(identifier: "en_US_POSIX")
        var safe = c.name.trimmingCharacters(in: .whitespacesAndNewlines)
        for ch in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", "\n", "\t"] {
            safe = safe.replacingOccurrences(of: ch, with: "_")
        }
        safe = safe.replacingOccurrences(of: " ", with: "_")
        if safe.isEmpty { safe = "course" }
        if safe.count > 40 { safe = String(safe.prefix(40)) }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safe)_复习资料_\(df.string(from: Date())).txt")
        do {
            try ExportText.markdown(course: c).write(to: url, atomically: true, encoding: .utf8)
            shareItem = ShareItem(url: url)
        } catch {
            alertText = "导出失败：\(error.localizedDescription)"
        }
    }
}
