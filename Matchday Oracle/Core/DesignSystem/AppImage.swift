import UIKit

/// Every image in Assets.xcassets.
///
///     imageView.image = .app(.logo)
///     imageView.image = .app(.logoMono)      // takes the view's tintColor
enum AppImage: String, CaseIterable {
    /// The MO logo in its own colours, with a light and a dark version.
    case logo = "MOLogo"
    /// The MO logo in one colour; it draws in whatever `tintColor` the view has.
    case logoMono = "MOLogoMono"

    var image: UIImage {
        guard let image = UIImage(named: rawValue) else {
            assertionFailure("Missing image asset \(rawValue)")
            return UIImage()
        }
        return image
    }
}

extension UIImage {
    /// `imageView.image = .app(.logo)`
    static func app(_ image: AppImage) -> UIImage { image.image }
}
