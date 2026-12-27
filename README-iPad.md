# 不寄笔记 iPad 复习端（NoGGNote for iPad）

> 和安卓版配套的「复习端」：**看考点卡片、搜索、考前速览、自测背诵**，并通过整库备份 JSON 与安卓版双向同步数据。
> 不录音、不录屏、不调用大模型；内录 / 外录 / AI 分析与生成卡片都在安卓手机版（v0.26+）完成。

> ✅ **已在云端 macOS（GitHub Actions · Xcode 16.4 · Release / arm64）编译通过**，产出未签名 `NoGGNote-iPad-unsigned.ipa`（约 283KB）。没有 Mac 也能把它装到 iPad：见「路线 A」。有 Mac 走「路线 B」。

---

## 一、装到 iPad（两条路线，都不需要上架 App Store）

### 路线 A：不用 Mac —— GitHub Actions 云端编译 + Windows 用 Sideloadly 装到 iPad（已实测跑通）

仓库：**https://github.com/Carpoooo/NoGGNote-iPad** （公开仓库，源码 + `.github/workflows/ios-build.yml`）

云端编译做了什么：推代码 → GitHub 免费提供的 macOS 构建机（Xcode 16.4）→
`xcodebuild -scheme NoGGNote -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO` →
把 `Payload/NoGGNote.app` 打成 `NoGGNote-unsigned.ipa` → 上传 Artifacts。全程约 1 分钟。
工作流固定用 `macos-15-intel`：macOS arm64 免费池经常排队十几分钟甚至分配不到，Intel 标准机秒分配，同样带 Xcode、同样免费。

**触发编译 / 取 ipa**
1. 打开仓库 **Actions → iOS Build → Run workflow → Run workflow**（或改任意 `NoGGNote/*.swift` 后 push 自动跑）。
2. 等约 1 分钟变成绿勾，页面底部 **Artifacts** 下载 `NoGGNote-unsigned-ipa`，解压得 `NoGGNote-unsigned.ipa`。
3. 这一步产物**未签名**，不能直接装，接下来用你自己的 Apple ID 在 Windows 上重签。

**Windows 上装到 iPad（Sideloadly）**
1. 装 **Sideloadly**：https://sideloadly.io/ 。需要 Apple 的 USB 驱动：装 Microsoft Store 的「**Apple 设备**」或 iTunes 即可。
2. iPad 用数据线连电脑：
   - iPad 上 **设置 → 隐私与安全性 → 开发者模式 → 打开 → 重启**（iPadOS 16 起必须，一次即可）；
   - 解锁时弹「信任此电脑」点信任。
3. 打开 Sideloadly：**IPA** 选 `NoGGNote-iPad-unsigned.ipa`；**Apple ID** 填你的 Apple ID；点 **Start**，按提示输密码（只在本地签名，不上传）。
4. 装完在 iPad：**设置 → 通用 → VPN与设备管理 → 开发者 App → 信任你的 Apple ID**。
5. 回桌面打开「不寄笔记」→ 首页「导入备份」选安卓导出的 JSON（见下文第二节）。

**免费 Apple ID 的限制**
- 签名 **7 天到期**：到期后 App 点开闪退（数据不丢），连电脑用 Sideloadly 重新装一次同一个 ipa 即可，不用重新编译。
- 同一 Apple ID 最多同时签 3 个自签 App。
- 付费开发者账号（$99/年）：有效期 1 年；还可做成 TestFlight 给朋友装（90 天一审期），同样不用上架。

> 如果 Sideloadly 报「Anisette / 登录失败」：换 Hosted Anisette 或在 Sideloadly 设置里点 Anisette 重试；也可能是 Apple 改了登录协议，更新 Sideloadly 到最新版即可。

### 路线 B：有 Mac，本机 Xcode 编译安装（不需要上架 App Store）

### 需要准备
- 一台 Mac（macOS 13+ 即可，Mac mini / MacBook 都行），装好 **Xcode 15 或更新版本**（App Store 免费下载）。
- 一根数据线 + 你的 iPad。
- 一个 Apple ID：
  - **免费 Apple ID**：可以装到自己的 iPad，但签名 **7 天到期**，到期后重新在 Xcode 里点一次 Run（或用 AltStore / SideStore 自动续签）。
  - **付费开发者账号（$99/年）**：签名有效期 1 年，可直接给朋友装机（设备 UDID 注册，最多 100 台），都不需要 App Store 审核。

### 步骤
1. 把整个 `NoGGNote-iPad` 文件夹拷到 Mac，双击 `NoGGNote.xcodeproj`。
2. 左侧选中项目 `NoGGNote` → TARGETS `NoGGNote` → **Signing & Capabilities**：
   - 勾选 **Automatically manage signing**；
   - Team 选你的 Apple ID（个人团队显示 `Your Name (Personal Team)`）；
   - 如果 Bundle Identifier 冲突（`com.noggnote.ipad` 被占），改成比如 `com.你的名字.noggnote.ipad`。
3. 顶部设备选择你的 iPad（首次需在 iPad 上：设置 → 隐私与安全性 → 开发者模式 打开并重启；并在「设置 → 通用 → VPN与设备管理」里信任你的开发者证书）。
4. 点 ▶ Run。首次安装完，在 iPad 上打开「不寄笔记」，按下面流程导入备份即可使用。
5. 想发给没有 Mac 的朋友：用付费开发者账号加对方设备 UDID 后，Product → Archive → Distribute App → **Release Testing (Ad Hoc)**，导出 `.ipa` 发给对方用 AltStore / Xcode / Apple Configurator 安装；**不需要 App Store 审核**（但对方设备要登记在你的账号下）。

> 最低系统：iPadOS 16.0。支持 iPad 与 iPhone（界面按 iPad 放大铺排，内容区最宽 860pt 居中）。
> 也可以用 XcodeGen：`brew install xcodegen && cd NoGGNote-iPad && xcodegen generate`（仓库里未附带 project.yml，直接用 xcodeproj 即可）。

---

## 二、和安卓手机版同步数据（推荐流程）

1. **安卓手机**（v0.26+）：首页右上角设置 → 页面最底部「数据与备份」→ 点 **导出整库备份** → 生成  
   `下载/不寄笔记/不寄笔记_备份_yyyyMMdd_HHmm.json`  
   在弹窗里点「分享 / 发送」，用微信 / QQ / AirDrop（Mac+iPad）/ 数据线发到 iPad；或者在 iPad 上让手机发到微信，再在 iPad 微信里用「其他应用打开」→ 存到「文件」。
2. **iPad**：打开「不寄笔记」→ 右上角 **导入备份**（或空页面中间的「导入安卓备份（.json）」）→ 选择那个 JSON。
   - 成功后会显示「已导入 N 门课程（新增 M 门），并合并已过勾选与自测标记」。
3. 在 iPad 上：进课程 → **考点清单**（搜索 / 筛选 / 重点在前 / 考前速览）和 **自测背诵**。  
   「已过」勾选、会了/模糊/不会 标记都实时存在 iPad 本机。
4. 刷完想同步回手机：iPad 首页点 **导出备份** → 生成 `不寄笔记_备份_yyyyMMdd_HHmm.json` → 分享到微信 / 发给手机 → 安卓手机：设置 → 数据与备份 → **从备份恢复** → 选这个 JSON。
   - 也可以：把导出的备份用「文件」App 放进手机或电脑中转。

### 同步规则（重要）
- 备份格式与安卓版 **完全一致**（`app / version / exportedAt / courses / done / quiz`），安卓版可直接「从备份恢复」。
- iPad 导入时：**同一门课（相同 id）以备份为准**；安卓上新增的课程会追加，不会丢。  
  已过勾选 / 自测标记：备份里该课非空则以备份为准，备份里没有则保留 iPad 上已有的。
- **安卓版「从备份恢复」会覆盖同一门课的卡片与转写**。所以：先拿安卓最新备份导入 iPad → 在 iPad 刷 → 导出备份 → 立刻导回安卓，避免安卓在这中间又改了同一门课。
- 备份 **不含 API Key，也不含录音音频**；卡片、转写、ppt/bank 原文等全部保留（iPad 原样存回安卓备份里的字段，包括 clips / rawTranscript 等）。
- 若要删除 iPad 上的课程：首页课程卡片右侧垃圾桶（只删 iPad 副本，不影响安卓）。

---

## 三、iPad 端功能

| 功能 | 说明 |
|---|---|
| 课程列表 | 卡片数、转写字数、速成课考点数、录音段数、重点/缺口统计；支持删除 |
| 考点清单 | 搜索（考点名、公式、适用条件、步骤骨架、易错点、出处）；筛选 全部 / 未过 / 缺口 / 重点 / 错题池；排序「重点在前」；「考前速览（只看结论）」两行一张卡片；点圆圈标记已过 |
| 自测背诵 | 范围 未掌握 / 只重点 / 错题池 / 全部，可打乱顺序；看题名先回忆 → 显示答案 → 自评 会了 / 模糊 / 不会，或跳过不标记；结算页统计 + 「只再刷模糊/不会的」；标记进度条实时统计 |
| 导出本课复习资料 | .txt（Markdown 排版），按 高 / 中 / 低 / 跳过 分组，含公式、条件、步骤、易错点、出处，以及速成课考点和转写正文 |
| 整库备份 | 导入 / 导出 JSON，与安卓互通；不会带 API Key |
| 使用说明 | 首页右上角「说明」里有同步步骤与规则 |

**不做的事**（iOS 系统也不允许）：录音 / 内录 / 悬浮窗 / 读取 B 站播放进度 / AI 调用。这些继续在安卓手机上做；安卓 v0.26 起还支持**粘贴 B 站链接直接下载音轨转写并分析**，连内录都不需要。

---

## 四、工程结构

```
NoGGNote-iPad/
├── NoGGNote.xcodeproj/
│   ├── project.pbxproj
│   └── project.xcworkspace/contents.xcworkspacedata
├── NoGGNote/
│   ├── NoGGNoteApp.swift     @main 入口 + Store 注入
│   ├── Models.swift          Course / Card / Point / QuizMarks 与备份 JSON 解析、复习资料 .txt 生成
│   ├── Store.swift           本地持久化 + 整库备份导入/导出（与安卓格式兼容）+ 已过/自测标记
│   ├── Components.swift      配色、Pill、FieldRow、CardRow、分享面板
│   ├── HomeView.swift        首页（导入/导出备份、课程列表、空状态、同步说明）
│   ├── CourseView.swift      课程页（统计、入口、导出本课资料）
│   ├── CardsView.swift       考点清单（搜索/筛选/排序/速览/已过勾选）
│   ├── QuizView.swift        自测背诵（设置/答题/结算）
│   ├── Assets.xcassets       应用图标 AppIcon（小肥鱼举着「不寄笔记」牌子）
│   └── Info.plist            应用名「不寄笔记」、版本 0.27、文件共享（Files 可见）
└── README-iPad.md            本文件
```

数据存放：`Application Support/NoGGNote/store.json`（本机）；导出备份与导出的复习资料写在自己的 `Documents` 或临时目录，再经系统分享面板发出去（AirDrop / 微信 / 存储到「文件」）。

---

## 五、常见问题

- **点「导入备份」看不到文件？** 确认选的是 `.json`；iOS「文件」里如果颜色发灰，先点一下右下角「浏览」→「我的 iPad」/ iCloud 云盘 找到微信/QQ 保存的文件；或者把 JSON 发到 Mac 用 AirDrop。
- **导入提示“不是不寄笔记的整库备份”**：选错文件了，必须是安卓版设置 →「导出整库备份」生成的那个 JSON（含 `courses`、`done`、`quiz`）。
- **免费账号 7 天后打不开？** 重新连 Mac 在 Xcode 里点 Run；免费签名到期只是无法启动，App 里的数据不会丢。
- **想换 Bundle ID**：只要改 Signing 里的 Bundle Identifier，App 数据按新 ID 独立，旧 ID 的数据不会自动迁移（重新导入备份即可恢复课程和进度）。
- **关于界面风格**：与安卓版同一套配色（#1B1F27 / #2B5BE3 / 灰底白卡），操作逻辑一致：勾选已过、自测自评、搜索筛选、考前速览。
