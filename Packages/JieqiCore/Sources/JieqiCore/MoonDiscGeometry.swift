import Foundation

/// 月轮亮面的几何。和 `MoonDisc` 用同一套朔望月相位，方便单测核对盈亏。
public enum MoonDiscGeometry {
    /// 朔望月长度，与界面月轮一致。
    public static let synodicMonth = 29.530588

    /// 初一为 0，接近下一朔为 1。
    public static func phase(lunarDay: Int) -> Double {
        Double(max(lunarDay, 1) - 1) / synodicMonth
    }

    /// 上半月亮面在右，下半月亮面在左。
    public static func isWaxing(lunarDay: Int) -> Bool {
        phase(lunarDay: lunarDay) < 0.5
    }

    /// 明暗界线相对月心的水平位置，单位是半径。正值在右，负值在左。
    /// 渐盈、渐亏都用 `cos(phase * 2π)`，不再对渐亏取负。
    public static func terminatorOffset(lunarDay: Int) -> Double {
        cos(phase(lunarDay: lunarDay) * 2 * Double.pi)
    }

    /// 亮面占月轮的比例。朔附近接近 0，望附近接近 1。
    public static func illuminatedFraction(lunarDay: Int) -> Double {
        (1 - terminatorOffset(lunarDay: lunarDay)) / 2
    }

    /// 亮面所在的一侧。接近望或朔时两侧几乎一样，返回 `nil`。
    public static func litSide(lunarDay: Int) -> LitSide? {
        let fraction = illuminatedFraction(lunarDay: lunarDay)
        if fraction <= 0.001 || fraction >= 0.999 {
            return nil
        }
        return isWaxing(lunarDay: lunarDay) ? .right : .left
    }

    public enum LitSide: String, Equatable {
        case left
        case right
    }
}
