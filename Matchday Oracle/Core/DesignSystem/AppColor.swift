import UIKit

/// Every colour in Assets.xcassets. Each one has a light and a dark value and switches with the system setting.
///
///     view.backgroundColor = .app(.surface)
///     label.textColor = .app(.onSurfaceVariant)
///     layer.borderColor = AppColor.outline.cgColor(for: traitCollection)
enum AppColor: String, CaseIterable {
    // Backgrounds
    case surface = "Surface"
    case surfaceContainer = "SurfaceContainer"
    case surfaceContainerHigh = "SurfaceContainerHigh"

    // Text and icons on backgrounds
    case onSurface = "OnSurface"
    case onSurfaceVariant = "OnSurfaceVariant"

    // Borders and dividers
    case outline = "Outline"
    case outlineVariant = "OutlineVariant"

    // Brand green
    case primary = "BrandPrimary"
    case onPrimary = "OnPrimary"
    case primaryContainer = "PrimaryContainer"
    case onPrimaryContainer = "OnPrimaryContainer"

    // Neutral accents
    case secondary = "BrandSecondary"
    case onSecondary = "OnSecondary"
    case secondaryContainer = "SecondaryContainer"
    case onSecondaryContainer = "OnSecondaryContainer"

    // Errors
    case error = "Error"
    case onError = "OnError"

    // Form guide (W / D / L)
    case formWin = "FormWin"
    case onFormWin = "OnFormWin"
    case formDraw = "FormDraw"
    case onFormDraw = "OnFormDraw"
    case formLoss = "FormLoss"
    case onFormLoss = "OnFormLoss"

    // The app's tint (same values as primary)
    case accent = "AccentColor"

    var color: UIColor {
        guard let color = UIColor(named: rawValue) else {
            assertionFailure("Missing colour asset \(rawValue)")
            return .magenta
        }
        return color
    }

    /// Layers (CALayer, CAShapeLayer) take a CGColor, which doesn't follow light/dark mode by itself:
    /// resolve it for the view's current traits, and again when they change.
    func cgColor(for traits: UITraitCollection) -> CGColor {
        color.resolvedColor(with: traits).cgColor
    }
}

extension UIColor {
    /// `view.backgroundColor = .app(.surface)`
    static func app(_ color: AppColor) -> UIColor { color.color }
}
