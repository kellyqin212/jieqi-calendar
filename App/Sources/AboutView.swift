import SwiftUI
import JieqiCore

struct AboutView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scrollAboutToEnd) private var scrollAboutToEnd

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("关于")
                        .font(.custom(Theme.serif, size: 40))

                    Text(AppCopy.stance)
                        .font(.custom(Theme.serif, size: 18))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    section(title: "插画") {
                        Text(AppCopy.aiNotice)
                        Text("二十四节气和十一个传统节日都有成稿，图里没有字。清明节与清明节气共用一张。北方小年和南方小年各自一张。")
                            .foregroundStyle(Theme.secondary(scheme))
                    }

                    section(title: "字体") {
                        Text(AppCopy.fontAttribution)
                        NavigationLink("查看字体许可全文") {
                            LicenseTextView(title: "思源宋体许可", resource: "OFL-SourceHanSerif")
                        }
                    }

                    section(title: "历法库") {
                        Text(AppCopy.libraryAttribution)
                        NavigationLink("查看 lunar-swift 许可全文") {
                            LicenseTextView(title: "lunar-swift 许可", resource: "LunarSwift-MIT")
                        }
                    }

                    section(title: "数据") {
                        Text(AppCopy.offline)
                        Text(AppCopy.timeNote)
                        Text(AppCopy.holidayNote)
                            .foregroundStyle(Theme.secondary(scheme))
                        Text(AppCopy.notePrivacy)
                            .foregroundStyle(Theme.secondary(scheme))
                    }

                    Text("版本 \(version)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary(scheme))
                }
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink(scheme))
                .padding(24)
                .frame(maxWidth: 680, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .defaultScrollAnchor(scrollAboutToEnd ? .bottom : .top)
            .background(Theme.paper(scheme))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func section(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.custom(Theme.serif, size: 22))
            content()
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.2.0"
    }
}

struct LicenseTextView: View {
    let title: String
    let resource: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            Text(load())
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Theme.ink(scheme))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .textSelection(.enabled)
        }
        .background(Theme.paper(scheme))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func load() -> String {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "没有找到许可文本。"
        }
        return text
    }
}
