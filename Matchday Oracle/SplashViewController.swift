import UIKit

/// The first screen after the system launch screen. The launch screen is only the "Surface" colour, so this
/// starts on the same colour and the M draws itself out of nothing — no jump between the two.
final class SplashViewController: UIViewController {

    private let monogram = MOMonogramView()
    private let prepare: () async -> Void
    private let onFinish: () -> Void

    /// - prepare: start-up work (read the Keychain, POST /v1/auth/refresh, GET /v1/teams).
    /// - onFinish: called once that work is done and the M has finished drawing.
    init(prepare: @escaping () async -> Void, onFinish: @escaping () -> Void) {
        self.prepare = prepare
        self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .app(.surface)
        monogram.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(monogram)
        NSLayoutConstraint.activate([
            monogram.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            monogram.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            monogram.widthAnchor.constraint(equalToConstant: 112),
            monogram.heightAnchor.constraint(equalToConstant: 64),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        monogram.play()
        Task { @MainActor in
            // Stay until the M has finished and been seen for a moment; longer if start-up work needs it.
            let hold = MOMonogramView.drawDuration + 1.0
            async let minimum: Void = { try? await Task.sleep(for: .seconds(hold)) }()
            await prepare()
            _ = await minimum
            onFinish()
        }
    }
}
