import Foundation

/// 按农历日给出月相名称。
/// 初一为朔，初七初八为上弦，十五十六为望，二十二二十三为下弦。
/// 其间的娥眉、盈凸、亏凸、残月，是按月相从缺到圆再缺回去的顺序排的。
public enum MoonPhase: String, CaseIterable, Equatable {
    case shuo = "朔"
    case eMei = "娥眉月"
    case shangXian = "上弦"
    case yingTu = "盈凸月"
    case wang = "望"
    case kuiTu = "亏凸月"
    case xiaXian = "下弦"
    case can = "残月"

    public static func of(lunarDay: Int) -> MoonPhase {
        switch lunarDay {
        case 1:
            return .shuo
        case 2...6:
            return .eMei
        case 7, 8:
            return .shangXian
        case 9...14:
            return .yingTu
        case 15, 16:
            return .wang
        case 17...21:
            return .kuiTu
        case 22, 23:
            return .xiaXian
        default:
            return .can
        }
    }
}
