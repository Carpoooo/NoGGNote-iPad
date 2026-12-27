import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    /// 同一个 View 上只挂一个 .sheet，用枚举区分「说明」和「分享备份」，避免两个 sheet 互相覆盖。
    private enum ActiveSheet: Identifiable {
        case help
        case share(URL)

        var id: String {
            switch self {
            case .help: return "help"
            case .share(let url): return "share-" + url.lastPathComponent
            }
        }
    }

    @EnvironmentObject private var store: Store
    @State private var showImporter = false
    @State private var activeSheet: ActiveSheet?
    @State private var alertText: String?
    @State private var pendingDelete: Course?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.pageBG.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("NoGGNote · iPad 复习端：看考点卡片、自测背诵；与安卓版通过整库备份 JSON 互通。")
                            .font(.system(size: 12))
                            .foregroundColor(.sub2)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if store.courses.isEmpty {
                            emptyView
                        } else {
                            HStack {
                                Text("课程（\(store.courses.count)）")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.sub2)
                                Spacer()
                                Button {
                                    exportBackup()
                                } label: {
                                    Label("导出备份", systemImage: "square.and.arrow.up")
                                        .font(.system(size: 14, weight: .medium))
                                }
                            }

                            ForEach(store.courses) { c in
                                HStack(alignment: .center, spacing: 6) {
                                    NavigationLink(value: c.id) {
                                        CourseRowView(course: c)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        pendingDelete = c
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 17))
                                            .foregroundColor(Color(red: 0.667, green: 0.267, blue: 0.267))
                                            .padding(8)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.black.opacity(0.05), lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: 860)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("不寄笔记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Label("导入备份", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        activeSheet = .help
                    } label: {
                        Label("说明", systemImage: "questionmark.circle")
                    }
                }
            }
            .navigationDestination(for: String.self) { id in
                CourseView(courseId: id)
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .plainText]) { result in
                switch result {
                case .success(let url):
                    importBackupFile(url)
                case .failure(let err):
                    alertText = "选择文件失败：\(err.localizedDescription)"
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .help:
                    HelpSheet()
                case .share(let url):
                    ShareSheet(items: [url])
                }
            }
            .alert("提示", isPresented: Binding(get: { alertText != nil }, set: { if !$0 { alertText = nil } })) {
                Button("好", role: .cancel) {}
            } message: {
                Text(alertText ?? "")
            }
            .confirmationDialog(
                "删除课程",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible
            ) {
                Button("删除「\(pendingDelete?.name ?? "")」", role: .destructive) {
                    if let c = pendingDelete { store.deleteCourse(id: c.id) }
                    pendingDelete = nil
                }
                Button("取消", role: .cancel) { pendingDelete = nil }
            } message: {
                Text("只会移除 iPad 上的这份副本，不影响安卓手机。")
            }
        }
    }

    // MARK: - 空状态

    private var emptyView: some View {
        VStack(spacing: 14) {
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 46))
                .foregroundColor(.sub2)
                .padding(.top, 40)
            Text("还没有课程")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.ink2)
            Text("这是给 iPad 用的「复习端」：录音转写和 AI 生成在安卓手机上完成。\n把安卓版的整库备份发到 iPad，导入后就能刷考点卡片、搜索速览和自测背诵。")
                .font(.system(size: 14))
                .foregroundColor(.sub2)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 12)
            Button {
                showImporter = true
            } label: {
                Text("导入安卓备份（.json）")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: 360)
                    .padding(.vertical, 14)
                    .background(Color.brand)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)

            Button("同步与使用说明") {
                activeSheet = .help
            }
            .font(.system(size: 14))
            .foregroundColor(.brand)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    // MARK: - 操作

    private func importBackupFile(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            alertText = try store.importBackup(data: data)
        } catch {
            alertText = "导入失败：\(error.localizedDescription)"
        }
    }

    private func exportBackup() {
        do {
            let url = try store.exportBackup()
            activeSheet = .share(url)
        } catch {
            alertText = "导出失败：\(error.localizedDescription)"
        }
    }
}

// MARK: - 首页课程行

private struct CourseRowView: View {
    let course: Course

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(course.name)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.ink2)
                .multilineTextAlignment(.leading)
            Text("卡片 \(course.cards.count) · 转写 \(course.transcript.count) 字 · 速成课考点 \(course.videoTopics.count) · 录音 \(course.clipsCount) 段")
                .font(.system(size: 12))
                .foregroundColor(.sub2)
            if !course.cards.isEmpty {
                Text("重点 \(course.highCount) · 缺口 \(course.gapCount)")
                    .font(.system(size: 12))
                    .foregroundColor(.brand)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - 同步与使用说明

struct HelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    section(
                        "这是什么",
                        "不寄笔记 iPad 复习端：只做考点卡片浏览、搜索筛选、考前速览、自测背诵（已过勾选 + 会了/模糊/不会标记）。不录音、不调用大模型——录音、内录、AI 分析和生成卡片都在安卓手机版完成。"
                    )
                    section(
                        "和安卓版同步数据",
                        "① 安卓手机：设置 → 数据与备份 → 「导出整库备份」，得到 不寄笔记_备份_yyyyMMdd_HHmm.json；用微信 / QQ / AirDrop / 数据线发到 iPad（或先存到「文件」App）。\n② iPad：回到首页，点右上角「导入备份」，选中这个 JSON。\n③ 在 iPad 上刷卡片、自测，进度保存在 iPad 本机。\n④ 刷完点首页的「导出备份」，把新备份发回安卓手机，在安卓版 设置 → 数据与备份 → 「从备份恢复」。\n\n注意：备份不含 API Key；恢复会以备份里的课程覆盖安卓上同一门课的卡片与转写，建议先导出再刷、刷完尽快导回。"
                    )
                    section(
                        "怎么用（快速上手）",
                        "① 首页右上「导入备份」选安卓导出的 JSON，课程就进来了。\n② 点课程 → 「考点清单」：搜索 / 筛选（全部、未过、缺口、重点、错题池）/ 重点在前 / 考前速览（只看结论，不截断）；点左侧圆圈标「已过」。\n③ 点课程 → 「自测背诵」：选范围 → 先回忆 → 显示答案 → 自评 会了 / 模糊 / 不会；结算页可只再刷模糊·不会的。\n④ 刷完回首页点「导出备份」，把新备份发回安卓恢复。\n标签含义：重点 = 很重要优先背；中 / 低 / 跳过 = 次重点 / 了解 / 不考；缺口 = 校内材料没讲透、靠速成课补的；材料原文 / 通用补充 = 来源。"
                    )
                    section(
                        "导入规则",
                        "• 同一门课（相同 id）以新备份为准；安卓上新增的课程会追加进来，不会丢。\n• 已过勾选和自测标记会按备份中非空的课程覆盖；备份里没有标记的课程则保留 iPad 上已有的。"
                    )
                    section(
                        "自测说明",
                        "先看考点名回忆，再点「显示答案」对照，然后自评 会了 / 模糊 / 不会（也可以跳过不标记）。模糊和不会会进错题池，可以只刷错题池，结算页还能「只再刷模糊/不会的」。自测标记与「已过」互相独立。"
                    )
                    section(
                        "关于",
                        "不寄笔记 NoGGNote · iPad 复习端 v0.27\n制作者：卡珀CARPO，由小肥鱼DeepSeek-V4.1 辅助制作。\n仅供个人学习使用，课程材料版权归原方。"
                    )
                }
                .padding(18)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .navigationTitle("同步与使用说明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.ink2)
            Text(body)
                .font(.system(size: 14))
                .foregroundColor(.ink2)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
