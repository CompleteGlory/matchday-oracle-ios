import Testing
import UIKit
@testable import Matchday_Oracle

/// Fails if an AppColor or AppImage case names an asset that isn't in Assets.xcassets (e.g. after a rename).
struct AssetTests {

    @Test(arguments: AppColor.allCases)
    func colourExists(_ color: AppColor) {
        #expect(UIColor(named: color.rawValue) != nil, "No colour asset named \(color.rawValue)")
    }

    @Test(arguments: AppImage.allCases)
    func imageExists(_ image: AppImage) {
        #expect(UIImage(named: image.rawValue) != nil, "No image asset named \(image.rawValue)")
    }
}
