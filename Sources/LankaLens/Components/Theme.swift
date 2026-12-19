import SwiftUI
import UIKit

/// Brand colours. Each one adapts automatically between light and dark mode.
extension Color {
    init(light: Color, dark: Color) {
        self.init(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }

    static let brandGreen = Color(light: Color(red: 0.10, green: 0.45, blue: 0.32),
                                  dark: Color(red: 0.30, green: 0.85, blue: 0.60))
    static let brandAmber = Color(light: Color(red: 0.85, green: 0.50, blue: 0.05),
                                  dark: Color(red: 1.00, green: 0.70, blue: 0.25))
    static let surface = Color(light: Color(red: 0.96, green: 0.98, blue: 0.97),
                               dark: Color(red: 0.07, green: 0.11, blue: 0.09))
}

extension FindingCategory {
    var tint: Color {
        switch self {
        case .food: return .brandAmber
        case .plant: return .brandGreen
        case .other: return .purple
        }
    }
}
