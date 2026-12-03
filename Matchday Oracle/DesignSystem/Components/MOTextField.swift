import UIKit

/// The design's text field: an uppercase label, a rounded field, and an error message under it.
///
/// - Field: surface-container fill, 1 pt outline border, 12 pt corners, 16 × 12 pt padding, 14 pt text.
/// - Focused: the border turns primary green.
/// - Error: the border turns brick red and a red pill with an error icon appears under the field.
/// - Password kinds get an eye button that shows and hides the text.
///
///     let email = MOTextField(label: "Email", placeholder: "you@example.com", kind: .email)
///     email.onChange = { [weak self] _ in self?.validate() }
///     email.errorMessage = "This email is already registered. Sign in instead."
///     email.errorMessage = nil                      // hides it again
final class MOTextField: UIView {

    /// Sets the keyboard, autofill, capitalisation and secure entry for the kind of value.
    enum Kind {
        case text
        case name
        case email
        case password       // signing in: autofills the saved password
        case newPassword    // signing up or resetting: lets iOS suggest a strong password
        case oneTimeCode    // the 6-digit email code
    }

    /// The UITextField itself, for a delegate, `returnKeyType` or `becomeFirstResponder()`.
    let textField = UITextField()

    var text: String {
        get { textField.text ?? "" }
        set { textField.text = newValue }
    }

    /// Called on every edit with the new text.
    var onChange: ((String) -> Void)?

    /// Shows the error under the field and turns the border red; nil hides it.
    var errorMessage: String? {
        didSet {
            guard errorMessage != oldValue else { return }
            errorLabel.text = errorMessage
            errorPill.isHidden = errorMessage == nil
            updateBorder()
            textField.accessibilityHint = errorMessage
            if let errorMessage {
                UIAccessibility.post(notification: .announcement, argument: errorMessage)
            }
        }
    }

    private let kind: Kind
    private let titleLabel = UILabel()
    private let box = UIView()
    private let eyeButton = UIButton(type: .system)
    private let errorPill = UIView()
    private let errorLabel = UILabel()

    init(label: String, placeholder: String? = nil, kind: Kind = .text) {
        self.kind = kind
        super.init(frame: .zero)
        build(label: label, placeholder: placeholder)
        apply(kind)
        updateBorder()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in self.updateBorder() }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @discardableResult
    override func becomeFirstResponder() -> Bool { textField.becomeFirstResponder() }

    // MARK: - Layout

    private func build(label: String, placeholder: String?) {
        titleLabel.attributedText = NSAttributedString(string: label.uppercased(), attributes: [
            .font: AppFont.labelSm.font, .kern: AppFont.labelSm.uppercaseKern,
            .foregroundColor: UIColor.app(.onSurfaceVariant),
        ])
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.isAccessibilityElement = false        // read as the field's label instead

        box.backgroundColor = .app(.surfaceContainer)
        box.layer.cornerRadius = Radius.md
        box.layer.cornerCurve = .continuous
        box.layer.borderWidth = 1
        box.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(focus)))

        textField.font = AppFont.bodyMd.font
        textField.adjustsFontForContentSizeCategory = true
        textField.textColor = .app(.onSurface)
        textField.tintColor = .app(.primary)
        textField.accessibilityLabel = label
        if let placeholder {
            textField.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [
                .foregroundColor: UIColor.app(.onSurfaceVariant),
            ])
        }
        textField.addAction(UIAction { [weak self] _ in self?.updateBorder() }, for: .editingDidBegin)
        textField.addAction(UIAction { [weak self] _ in self?.updateBorder() }, for: .editingDidEnd)
        textField.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.onChange?(self.text)
        }, for: .editingChanged)

        eyeButton.tintColor = .app(.onSurfaceVariant)
        eyeButton.addAction(UIAction { [weak self] _ in self?.toggleSecureEntry() }, for: .primaryActionTriggered)

        let row = UIStackView(arrangedSubviews: [textField, eyeButton])
        row.spacing = Spacing.sm
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(row)

        let errorIcon = UIImageView(image: UIImage(systemName: "exclamationmark.circle.fill"))
        errorIcon.tintColor = .app(.onError)
        errorIcon.preferredSymbolConfiguration = .init(font: AppFont.bodyMd.font)
        errorIcon.setContentHuggingPriority(.required, for: .horizontal)
        errorLabel.font = AppFont.bodySm.font
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.textColor = .app(.onError)
        errorLabel.numberOfLines = 0
        let errorRow = UIStackView(arrangedSubviews: [errorIcon, errorLabel])
        errorRow.spacing = Spacing.xs
        errorRow.alignment = .center
        errorRow.translatesAutoresizingMaskIntoConstraints = false
        errorPill.backgroundColor = .app(.error)
        errorPill.layer.cornerRadius = Radius.md
        errorPill.layer.cornerCurve = .continuous
        errorPill.addSubview(errorRow)
        errorPill.isHidden = true
        errorPill.accessibilityElementsHidden = true      // announced, and read as the field's hint

        // label · 4 · field · 8 · error (the design's 4 pt gap plus the pill's own 4 pt margin)
        let stack = UIStackView(arrangedSubviews: [titleLabel, box, errorPill])
        stack.axis = .vertical
        stack.spacing = Spacing.xs
        stack.setCustomSpacing(Spacing.sm, after: box)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),

            row.topAnchor.constraint(equalTo: box.topAnchor, constant: Spacing.md),
            row.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -Spacing.md),
            row.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: Spacing.lg),
            row.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -Spacing.md),
            box.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),

            errorRow.topAnchor.constraint(equalTo: errorPill.topAnchor, constant: Spacing.xs),
            errorRow.bottomAnchor.constraint(equalTo: errorPill.bottomAnchor, constant: -Spacing.xs),
            errorRow.leadingAnchor.constraint(equalTo: errorPill.leadingAnchor, constant: Spacing.md),
            errorRow.trailingAnchor.constraint(equalTo: errorPill.trailingAnchor, constant: -Spacing.md),
        ])
    }

    private func apply(_ kind: Kind) {
        let isPassword = kind == .password || kind == .newPassword
        eyeButton.isHidden = !isPassword
        textField.isSecureTextEntry = isPassword
        textField.autocorrectionType = kind == .text ? .default : .no
        textField.spellCheckingType = kind == .text ? .default : .no
        textField.autocapitalizationType = kind == .name ? .words : kind == .text ? .sentences : .none
        switch kind {
        case .text: break
        case .name: textField.textContentType = .name
        case .email:
            textField.textContentType = .username        // pairs with the password for autofill
            textField.keyboardType = .emailAddress
        case .password: textField.textContentType = .password
        case .newPassword:
            textField.textContentType = .newPassword
            textField.passwordRules = UITextInputPasswordRules(descriptor: "minlength: 8; required: lower; required: upper; required: digit;")
        case .oneTimeCode:
            textField.textContentType = .oneTimeCode
            textField.keyboardType = .numberPad
        }
        updateEye()
    }

    // MARK: - State

    private func updateBorder() {
        let color: AppColor = errorMessage != nil ? .error : textField.isFirstResponder ? .primary : .outline
        box.layer.borderColor = color.cgColor(for: traitCollection)
    }

    private func toggleSecureEntry() {
        // Switching secure entry on an existing value makes the next keystroke clear it; re-inserting avoids that.
        let current = text
        textField.isSecureTextEntry.toggle()
        if textField.isFirstResponder {
            textField.text = nil
            textField.insertText(current)
        }
        updateEye()
    }

    private func updateEye() {
        let hidden = textField.isSecureTextEntry
        eyeButton.setImage(UIImage(systemName: hidden ? "eye" : "eye.slash",
                                   withConfiguration: UIImage.SymbolConfiguration(font: AppFont.bodyMd.font)),
                           for: .normal)
        eyeButton.accessibilityLabel = hidden ? "Show password" : "Hide password"
    }

    @objc private func focus() { textField.becomeFirstResponder() }
}
