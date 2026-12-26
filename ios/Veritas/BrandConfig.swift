import Foundation
import SwiftUI
import UIKit

struct BrandConfig {
    let name: String
    let appUrl: URL
    let backgroundColorHex: String
    let pushAppId: String
    let pushApiUrl: String
    let pushRegistrationMode: String

    static let shared: BrandConfig = {
        let fallbackUrl = URL(string: "https://luxveritas.app")!
        guard
            let path = Bundle.main.path(forResource: "Brand", ofType: "plist"),
            let dict = NSDictionary(contentsOfFile: path) as? [String: Any]
        else {
            return BrandConfig(
                name: "Veritas",
                appUrl: fallbackUrl,
                backgroundColorHex: "#070707",
                pushAppId: "69f67135f4b5e8717434ca7b",
                pushApiUrl: "https://app.base44.com",
                pushRegistrationMode: "base44"
            )
        }

        let name = (dict["name"] as? String) ?? "Veritas"
        let urlString = (dict["appUrl"] as? String) ?? "https://luxveritas.app"
        let url = URL(string: urlString) ?? fallbackUrl
        let bg = (dict["backgroundColor"] as? String) ?? "#070707"
        let pushAppId = (dict["pushAppId"] as? String) ?? "69f67135f4b5e8717434ca7b"
        let pushApiUrl = (dict["pushApiUrl"] as? String) ?? "https://app.base44.com"
        let pushMode = (dict["pushRegistrationMode"] as? String) ?? "base44"

        return BrandConfig(
            name: name,
            appUrl: url,
            backgroundColorHex: bg,
            pushAppId: pushAppId,
            pushApiUrl: pushApiUrl,
            pushRegistrationMode: pushMode
        )
    }()

    var primaryHost: String {
        appUrl.host?.lowercased() ?? "luxveritas.app"
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (7, 7, 7)
        }
        self.init(
            red: CGFloat(r) / 255.0,
            green: CGFloat(g) / 255.0,
            blue: CGFloat(b) / 255.0,
            alpha: 1.0
        )
    }
}

extension Color {
    init(hex: String) {
        self.init(UIColor(hex: hex))
    }
}
