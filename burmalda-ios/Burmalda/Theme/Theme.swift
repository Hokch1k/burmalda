import Foundation
import SwiftUI

enum Theme {
    static let ink = Color(hex: "#09060F")
    static let inkElevated = Color(hex: "#140C20")
    static let cream = Color(hex: "#FFF7E8")
    static let muted = Color(hex: "#A89FB5")
    static let lime = Color(hex: "#D9FF63")
    static let limeDeep = Color(hex: "#B6EE38")
    static let orange = Color(hex: "#FF8A3D")
    static let pink = Color(hex: "#FF3D8B")
    static let violet = Color(hex: "#8B5CF6")
    static let cyan = Color(hex: "#42E8E0")

    static func display(_ size: CGFloat) -> Font {
        .custom("Unbounded-ExtraBold", size: size)
    }

    static func displayBold(_ size: CGFloat) -> Font {
        .custom("Unbounded-Bold", size: size)
    }

    static func body(_ size: CGFloat) -> Font {
        .custom("Manrope-Regular", size: size)
    }

    static func medium(_ size: CGFloat) -> Font {
        .custom("Manrope-Medium", size: size)
    }

    static func semibold(_ size: CGFloat) -> Font {
        .custom("Manrope-SemiBold", size: size)
    }

    static func bold(_ size: CGFloat) -> Font {
        .custom("Manrope-Bold", size: size)
    }

    static func extraBold(_ size: CGFloat) -> Font {
        .custom("Manrope-ExtraBold", size: size)
    }
}

extension Color {
    init(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") {
            value.removeFirst()
        }

        var number: UInt64 = 0
        Scanner(string: value).scanHexInt64(&number)

        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        if value.count == 8 {
            alpha = Double((number & 0xFF00_0000) >> 24) / 255
            red = Double((number & 0x00FF_0000) >> 16) / 255
            green = Double((number & 0x0000_FF00) >> 8) / 255
            blue = Double(number & 0x0000_00FF) / 255
        } else {
            alpha = 1
            red = Double((number & 0xFF_0000) >> 16) / 255
            green = Double((number & 0x00_FF00) >> 8) / 255
            blue = Double(number & 0x00_00FF) / 255
        }

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
