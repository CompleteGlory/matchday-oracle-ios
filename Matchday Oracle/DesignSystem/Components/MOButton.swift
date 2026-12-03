import UIKit

/// The design's buttons.
///
/// - `.primary`: the full-width green button ("Create account", "Confirm email", "Continue"). 12 pt corners,
///   20 × 12 pt padding, 14 pt semibold. Disabled shows at 40 % opacity; loading shows a spinner and a loading title
///   and ignores taps, at full colour.
/// - `.link`: green text ("Send a new code", "Change").
/// - `.subtle`: grey text ("Back to sign in").
///
///     let create = MOButton("Create account") { [weak self] in self?.submit() }
///     create.isEnabled = false                // until the form is valid
///     create.isLoading = true                 // while the request runs
///     create.loadingTitle = "Creating account…"
final class MOButton: UIButton {

    enum Style { case primary, link, subtle }

    let style: Style

    var title: String { didSet { setNeedsUpdateConfiguration() } }

    /// Shown with the spinner while `isLoading`; the normal title if nil.
    var loadingTitle: String? { didSet { setNeedsUpdateConfiguration() } }

    /// Shows the spinner and ignores taps. Keeps full colour, unlike `isEnabled = false`.
    var isLoading = false {
        didSet {
            guard isLoading != oldValue else { return }
            isUserInteractionEnabled = !isLoading
            setNeedsUpdateConfiguration()
            accessibilityValue = isLoading ? (loadingTitle ?? "Loading") : nil
        }
    }

    /// An optional SF Symbol after the title, e.g. "arrow.right" for "Continue →".
    var trailingSymbol: String? { didSet { setNeedsUpdateConfiguration() } }

    init(_ title: String, style: Style = .primary, action: (() -> Void)? = nil) {
        self.style = style
        self.title = title
        super.init(frame: .zero)
        if let action {
            addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        }
        // UIKit only calls updateConfiguration() on a button that already has a configuration.
        configuration = style == .primary ? .filled() : .plain()
        updateConfiguration()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isEnabled: Bool {
        didSet { setNeedsUpdateConfiguration() }
    }

    override func updateConfiguration() {
        var config: UIButton.Configuration
        switch style {
        case .primary:
            config = .filled()
            // Set directly (not only base colours) so UIKit doesn't swap in its grey disabled look.
            config.background.backgroundColor = .app(.primary)
            config.baseForegroundColor = .app(.onPrimary)
            config.background.cornerRadius = Radius.md
            config.cornerStyle = .fixed
            config.contentInsets = .init(top: Spacing.md, leading: Spacing.xl, bottom: Spacing.md, trailing: Spacing.xl)
        case .link, .subtle:
            config = .plain()
            config.baseForegroundColor = .app(style == .link ? .primary : .onSurfaceVariant)
            // Text buttons are small; the insets keep the tap area near 44 pt tall.
            config.contentInsets = .init(top: Spacing.md, leading: Spacing.xs, bottom: Spacing.md, trailing: Spacing.xs)
        }

        let font = (style == .primary ? AppFont.labelLg : AppFont.labelMd).font
        let shown = isLoading ? (loadingTitle ?? title) : title
        let color = config.baseForegroundColor ?? .app(.onPrimary)
        config.attributedTitle = AttributedString(shown, attributes: AttributeContainer([.font: font,
                                                                                         .foregroundColor: color]))
        config.imageColorTransformer = UIConfigurationColorTransformer { _ in color }
        config.activityIndicatorColorTransformer = UIConfigurationColorTransformer { _ in color }
        config.titleLineBreakMode = .byTruncatingTail

        config.showsActivityIndicator = isLoading
        config.imagePadding = Spacing.sm
        if !isLoading, let trailingSymbol {
            config.image = UIImage(systemName: trailingSymbol,
                                   withConfiguration: UIImage.SymbolConfiguration(font: font, scale: .small))
            config.imagePlacement = .trailing
        }

        // The design dims a disabled button as a whole (opacity 40 %) rather than greying it out.
        configuration = config
        alpha = isEnabled ? 1 : 0.4
    }
}
