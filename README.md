# 素历

干净的节气农历文化日历。看公历、农历、二十四节气和传统节日。不做宜忌、运势和吉凶判断，也不放广告。

应用显示名暂定为「素历」，还不是商店里的最终名字。工程标识是 `app.suishi.calendar`。

## 最低系统版本

**iOS 17。** 支持 iPhone 和 iPad。iPhone 保持竖屏，iPad 可竖屏和横屏。

小组件是这款应用的主界面之一。从 iOS 17 起，WidgetKit 要求用 `containerBackground` 绘制小组件背景，再往前兼容就要维持两套小组件代码。StoreKit 2 到 iOS 17 也已经稳定。写这个骨架的时候是 2026 年 11 月，iOS 17 已经发布三年，仍覆盖日常在用的机型。再把最低版本放到 iOS 16 或更早，省不下什么用户，却会把小组件和购买层拆成两支。

## 在没有 Mac 的情况下看结果

仓库是公开的。GitHub 托管的 macOS 运行器对公开仓库免费，不需要租云 Mac，也不需要本机安装 Xcode。

1. 打开本仓库的 **Actions**。
2. **CI** 在每次推送和每个拉取请求上运行：用 XcodeGen 生成工程，在 iOS 模拟器里编译应用和小组件，并跑单元测试。绿色勾表示通过。点进某一次运行可以看编译和测试日志。
3. **Screenshots** 会在拉取请求上跑一次。以后要再看界面，在 Actions 里选中 Screenshots，右侧 **Run workflow** 手动运行。它会启动模拟器、打开应用，并把截图上传为构建产物。
4. 打开某一次 Screenshots 运行，页面底部的 **Artifacts** 里有一份 `screenshots`，里面是这些图：
   - `home.png`：2026-06-21 夏至的今日页
   - `term.png`：夏至的节气详情
   - `festival.png`：2026-02-17 春节
   - `month.png`：2026 年 6 月的月历，年、月两个下拉在默认状态
   - `month-year-menu.png`：年份菜单打开，停在今年
   - `month-month-menu.png`：月份菜单打开
   - `month-2035-08.png`：跳到 2035 年 8 月，显示回到今天
   - `intro-*.png`：立春、清明、大雪、中秋、元宵、北方小年的摘要；`intro-qingming-detail.png` 与 `intro-zhongqiu-detail.png` 是展开后的详文
   - `interval-shuo.png`、`interval-shangxian.png`、`interval-wang.png`、`interval-xiaxian.png`：中间日的月相。`interval-quote.png` 是打开的每日一句
   - `about.png`：关于页，含人工智能标识和字体许可
   - `widgets.png`：小、中两款小组件的预览
   - `dongzhi.png`：2026-12-22 冬至的今日页
   - `between.png`：2026-12-25，冬至和小寒之间
   - `phone-*.png`：6.1 英寸，带底部标签栏。北方小年、雨水、元宵、冬至，以及节气之间的一天
   - `se-*.png`：同一组页面，iPhone SE
   - `max-*.png`：同一组页面，Pro Max
   - `dark-*.png`：模拟器设为深色模式，应用仍是素纸。北方小年 2027-01-30、大雪 2026-12-07、节气之间的 2026-12-05、月历、小组件

今日、节气详情、月历、关于和小组件把日期固定在 2026 年 6 月 21 日（夏至）。节日那张固定在 2026 年 2 月 17 日（春节）。冬至和节气之间的两张分别固定在 2026-12-22 和 2026-12-25。看到的都不是运行当天。

模拟器编译不签名，不需要在这台流水线里放证书。要装到真机，用文末的 **TestFlight** 工作流。

## 本地生成工程

工程描述在 `project.yml`，用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 生成 `Suishi.xcodeproj`。生成物不入库，避免和 `project.yml` 各写一套。

```bash
brew install xcodegen
xcodegen generate
```

然后用 Xcode 打开 `Suishi.xcodeproj`。运行方案已经挂上 `Config/Configuration.storekit`，可以在模拟器里测试 25 元的非消耗型商品。这个文件只供本地测试，App Store Connect 里还没有正式商品。

## 插画文件

成稿在 `App/Resources/Illustrations/`，JPEG，768×1280，图里没有字。应用按拼音找图，找不到就用 `placeholder.png`。目录是 Xcode 的 folder reference，生成工程时会整夹带走。

二十四节气和十一个节日都已放好，共 35 张。清明节与节气共用 `qingming.jpg`。代码里的节日标识仍是 `beifangxiaonian`、`nanfangxiaonian`，对应的文件是 `xiaonian_north.jpg`、`xiaonian_south.jpg`。

节气 24 个：`lichun` `yushui` `jingzhe` `chunfen` `qingming` `guyu` `lixia` `xiaoman` `mangzhong` `xiazhi` `xiaoshu` `dashu` `liqiu` `chushu` `bailu` `qiufen` `hanlu` `shuangjiang` `lidong` `xiaoxue` `daxue` `dongzhi` `xiaohan` `dahan`

节日 11 个：`chunjie` `chuxi` `yuanxiao` `duanwu` `qixi` `zhongyuan` `zhongqiu` `chongyang` `laba` `xiaonian_north` `xiaonian_south`

小组件扩展内存紧。中号小组件用的是 `Widget/Resources/Illustrations/` 里的 480×800 缩小版，解码时再把长边限制在 960 像素。从成稿重新生成：

```bash
bash scripts/make-widget-illustrations.sh
```

`placeholder.png` 是脚本画的素纸，不是节气成稿。重新生成：

```bash
python3 scripts/make-placeholder-art.py
```

## 字体

节气名使用思源宋体简体区域子集 **Source Han Serif CN**（与 Noto Serif CJK 是同一套字体），许可是 SIL Open Font License 1.1。许可全文在 `Licenses/OFL-SourceHanSerif.txt`，应用「关于」里也能打开。

嵌入的是裁过的子集 `App/Resources/Fonts/JieqiSong-Regular.otf`。OFL 把 **Source** 定为保留名称，改过的字体不能再叫 Source，所以程序里的字体名是 **Jieqi Song**。字体不单独出售。

要从上游字体重新裁字：

```bash
python3 scripts/subset-font.py /path/to/SourceHanSerifCN-Regular.otf
```

上游压缩包：<https://github.com/adobe-fonts/source-han-serif/releases/download/2.003R/14_SourceHanSerifCN.zip> 里的 `SubsetOTF/CN/SourceHanSerifCN-Regular.otf`。

## 历法库

使用 [lunar-swift 1.1.9](https://github.com/6tail/lunar-swift)（MIT，Copyright (c) 2023 6tail），通过 Swift Package Manager 按精确版本引入。它带有 Package.swift，可以在应用和小组件里直接调用，不必再包一层 JavaScript。

代码只使用公历、农历、节气和本应用列出的传统节日。不调用宜忌、八字、佛历、道历或吉神方位。许可全文在 `Licenses/LunarSwift-MIT.txt`。

交节时刻和「今天」都按北京时间（`Asia/Shanghai`）计算，不跟设备时区走。界面上写明这是用来读物候的，不是择日依据。库本身按「现状」提供，不附带官方认证；单元测试用若干已公布的日期做对照，例如 2026 年夏至是 6 月 21 日、农历五月初七。

法定节假日按地区读取本地年表，覆盖 2025、2026、2027 年。默认跟随系统地区：`CN` 中国大陆、`HK` 中国香港、`TW` 中国台湾、`US` 美国、`SG` 新加坡；其他地区只按周末区分休息日。关于页可以改成上述地区，或关掉法定节假日标识。中国大陆用国务院办公厅通知，含调休补班；香港用 GovHK 公众假期；台湾用行政院人事行政总处办公日历表；美国用 OPM 联邦假日和观察日；新加坡用人力部公共假期和补假。都不联网，也不读取定位。月历顶部可以看见并切换当前生效的法定节假日地区，和关于页同一份选择。备注写在本机 JSON 里。提醒默认用系统闹钟（iOS 26 及以上的 AlarmKit）；选普通通知、系统低于 iOS 26，或闹钟权限被拒绝时，改用本地通知。都不经过服务器。

## 这一版有什么，还没有什么

有：首页（当天公历、农历、年柱月柱日柱；节气日和节日显示对应插画与标题，两个节气之间的日子写「上一节气后第几天 · 距下一节气还有几天」，不再借用上一张节气图；左右滑动可看前后一天）、节气详情、月历（农历日、节气、传统节日；首尾周补齐邻月日期；工作日和休息日分色；按地区显示 2025–2027 年法定节假日，中国大陆和台湾含补班；左右滑动换月；点开任意一天，用和首页同一套版式看这一天，再返回月历）、某一天的本地备注和可选提醒、小和中两款小组件、关于页、StoreKit 2 购买层和本地测试配置、节气与农历的单元测试。全套 35 张节气和节日插画已经放进应用。

还没有：大号月历小组件、第二套插画、真正的 App Store 商品。购买按钮在模拟器里读得到本地配置时才能点；点了也不会换上第二套图，因为那套图还没画。

## 上传到 TestFlight

`.github/workflows/testflight.yml` 在 macOS 运行器上用 Xcode 26 归档，自动签名后把 ipa 交给 TestFlight。营销版本沿用 `project.yml` 里的 `MARKETING_VERSION`（现在是 0.2.0）。构建号用这次运行的 `github.run_number`，应用和小组件相同。`App/Info.plist` 里的 `ITSAppUsesNonExemptEncryption` 已经是 `false`，构建不会停在出口合规问卷上。

工作流不会在普通推送或拉取请求上跑。合并到默认分支之后，打开 Actions 里的 **TestFlight**，点 **Run workflow**。推送 `v` 开头的标签（例如 `v0.1.0`）也会触发。GitHub 只能手动运行默认分支上已经存在的工作流，合并之前点不了。同一次运行再点 Re-run 会用同一个构建号，Apple 会拒收重复的包；要再传一次，重新 Run workflow，让 `github.run_number` 往上走。

签名不把证书放进仓库。运行器每次都是空钥匙串。归档本身不签名：那一步如果走自动签名，Xcode 会向 Apple 要开发描述文件，而开发描述文件必须先登记至少一台设备。这个账户还没有登记设备。导出 ipa 时才签名，方式是 `app-store-connect`，Xcode 用 API 密钥和 `-allowProvisioningUpdates` 申请云端托管的 Apple Distribution 证书，以及两个 App Store 描述文件。这种描述文件不含设备列表。证书留在 Apple 那边，下一台运行器还会用同一张。密钥写到 `~/.appstoreconnect/private_keys/`，步骤结束就删，不写进日志。上传用 `xcrun altool --upload-app`。工作流上传完就结束，不等 Apple 处理完构建。

**API 密钥的角色必须是 Admin。** 创建分发证书和分发描述文件，Apple 只允许 Account Holder 或 Admin。App Manager 可以上传已经签好的包，不能创建这些签名材料。fastlane 的 `cert` 和 `sigh` 也要 Admin，而且 `cert` 的私钥下不回来：每台新运行器都会再申请一张分发证书，直到账户达到张数上限。所以这里不用 fastlane。

账户持有人要做的是：

1. 在 App Store Connect 的「用户和访问」→「集成」→ App Store Connect API 里新建一把**团队密钥**，角色选 **Admin**。已有密钥的角色改不了，只能新建。Issuer ID 不变。
2. 下载新的 `.p8`（只能下载一次）。把 Actions 机密 `ASC_KEY_ID` 和 `ASC_KEY_P8` 换成这把新密钥。`ASC_ISSUER_ID` 和 `APPLE_TEAM_ID`（`MCP59SV9HP`）不用改。
3. 接受最新的 Apple Developer Program 许可协议。要卖内购，还要签 Paid Applications Agreement。这两份协议只能由账户持有人接受，API 密钥签不了。

内购商品仍然要在 App Store Connect 里单独建：非消耗型，产品 ID `app.suishi.theme.premium`，价格 25 元人民币。`Config/Configuration.storekit` 只给模拟器测试。免费下载和农历、节气查阅保持不变，付费只解锁第二套插画和进阶小组件。
