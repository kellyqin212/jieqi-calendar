import Foundation

/// 二十四节气。`pinyin` 与插画文件名一致：`lichun.jpg` 放在插画目录里。
public enum SolarTerm: String, CaseIterable, Identifiable {
    case lichun = "立春"
    case yushui = "雨水"
    case jingzhe = "惊蛰"
    case chunfen = "春分"
    case qingming = "清明"
    case guyu = "谷雨"
    case lixia = "立夏"
    case xiaoman = "小满"
    case mangzhong = "芒种"
    case xiazhi = "夏至"
    case xiaoshu = "小暑"
    case dashu = "大暑"
    case liqiu = "立秋"
    case chushu = "处暑"
    case bailu = "白露"
    case qiufen = "秋分"
    case hanlu = "寒露"
    case shuangjiang = "霜降"
    case lidong = "立冬"
    case xiaoxue = "小雪"
    case daxue = "大雪"
    case dongzhi = "冬至"
    case xiaohan = "小寒"
    case dahan = "大寒"

    public var id: String { rawValue }
    public var name: String { rawValue }

    /// 资源文件名（不含扩展名）。与枚举 case 名相同。
    public var pinyin: String {
        switch self {
        case .lichun: return "lichun"
        case .yushui: return "yushui"
        case .jingzhe: return "jingzhe"
        case .chunfen: return "chunfen"
        case .qingming: return "qingming"
        case .guyu: return "guyu"
        case .lixia: return "lixia"
        case .xiaoman: return "xiaoman"
        case .mangzhong: return "mangzhong"
        case .xiazhi: return "xiazhi"
        case .xiaoshu: return "xiaoshu"
        case .dashu: return "dashu"
        case .liqiu: return "liqiu"
        case .chushu: return "chushu"
        case .bailu: return "bailu"
        case .qiufen: return "qiufen"
        case .hanlu: return "hanlu"
        case .shuangjiang: return "shuangjiang"
        case .lidong: return "lidong"
        case .xiaoxue: return "xiaoxue"
        case .daxue: return "daxue"
        case .dongzhi: return "dongzhi"
        case .xiaohan: return "xiaohan"
        case .dahan: return "dahan"
        }
    }

    /// 约四十字到七十字的短说明，只讲时令，不讲宜忌。
    public var summary: String { Introductions.summary(for: self) }

    /// 一百五十字以上的详文，含三候与习俗。
    public var detail: String { Introductions.detail(for: self) }
}
