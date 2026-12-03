import UIKit

/// The design's text styles. Sizes and weights come from the Stitch tokens; the family is the system font until
/// Inter and Barlow Condensed are added. Every style grows with Dynamic Type.
///
///     label.font = AppFont.bodyMd.font
///     label.adjustsFontForContentSizeCategory = true
enum AppFont {
    case labelSm    // 12 medium: field labels, uppercase
    case labelMd    // 12 semibold: small links, "BACK"
    case labelLg    // 14 semibold: buttons
    case bodySm     // 13 regular: helper and error text
    case bodyMd     // 14 regular: text field input

    private var spec: (size: CGFloat, weight: UIFont.Weight, style: UIFont.TextStyle) {
        switch self {
        case .labelSm: (12, .medium, .caption1)
        case .labelMd: (12, .semibold, .caption1)
        case .labelLg: (14, .semibold, .subheadline)
        case .bodySm: (13, .regular, .footnote)
        case .bodyMd: (14, .regular, .subheadline)
        }
    }

    var font: UIFont {
        let s = spec
        return UIFontMetrics(forTextStyle: s.style).scaledFont(for: .systemFont(ofSize: s.size, weight: s.weight))
    }

    /// Letter spacing of the uppercase labels (`tracking-wider`, 0.05 em).
    var uppercaseKern: CGFloat { spec.size * 0.05 }
}

/// The design's spacing tokens, in points.
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let section: CGFloat = 24
    static let pageMargin: CGFloat = 16
}

/// Corner radii: `sm` for small chips, `md` for fields, buttons and cards.
enum Radius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
}
