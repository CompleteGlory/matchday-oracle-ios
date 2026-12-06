import UIKit

/// The "MO" monogram from the Stitch splash, drawn with Core Animation in the design's 84×48 grid.
/// The M draws itself in `drawDuration` (ease-out); the O's two arcs turn once every `spinDuration`, forever.
///
/// Colours: the green arc is the view's `tintColor` (the app's AccentColor unless you set one), and the
/// M and the other arc are `inkColor` (OnSurface unless you set one). Both follow light/dark mode.
final class MOMonogramView: UIView {

    /// How long the M takes to draw. The Stitch design uses 0.8 s.
    static let drawDuration: CFTimeInterval = 1.6
    /// One full turn of the O. The Stitch design uses 6 s.
    static let spinDuration: CFTimeInterval = 10

    private let mLayer = CAShapeLayer()
    private let oLayer = CALayer()            // holds both arcs; this is what turns
    private let greenArc = CAShapeLayer()
    private let inkArc = CAShapeLayer()

    private let circumference = 2 * CGFloat.pi * 15   // the O's radius is 15

    /// Colour of the M and the plain arc. nil = the "OnSurface" colour.
    var inkColor: UIColor? { didSet { applyColors() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityLabel = "Matchday Oracle"
        for shape in [mLayer, greenArc, inkArc] {
            shape.fillColor = nil
            shape.lineCap = .round
            shape.lineJoin = .round
        }
        layer.addSublayer(mLayer)
        oLayer.addSublayer(greenArc)
        oLayer.addSublayer(inkArc)
        layer.addSublayer(oLayer)

        // stroke-dasharray="49 100"
        greenArc.strokeStart = 0
        greenArc.strokeEnd = 49 / circumference
        // stroke-dasharray="30 100" stroke-dashoffset="-56.6"
        inkArc.strokeStart = 56.6 / circumference
        inkArc.strokeEnd = 86.6 / circumference

        applyColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in self.applyColors() }
    }

    override func tintColorDidChange() {
        super.tintColorDidChange()
        applyColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// The design shows it at 112×64.
    override var intrinsicContentSize: CGSize { CGSize(width: 112, height: 64) }

    override func layoutSubviews() {
        super.layoutSubviews()
        let u = bounds.width / 84                       // one SVG unit in points
        let lineWidth = 4 * u

        // d="M8 40V10L22 26L36 10V40"
        let m = UIBezierPath()
        m.move(to: CGPoint(x: 8 * u, y: 40 * u))
        m.addLine(to: CGPoint(x: 8 * u, y: 10 * u))
        m.addLine(to: CGPoint(x: 22 * u, y: 26 * u))
        m.addLine(to: CGPoint(x: 36 * u, y: 10 * u))
        m.addLine(to: CGPoint(x: 36 * u, y: 40 * u))
        mLayer.frame = bounds
        mLayer.path = m.cgPath

        // circle cx=62 cy=24 r=15, turned -135° like the SVG's transform
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        oLayer.bounds = CGRect(x: 0, y: 0, width: 30 * u, height: 30 * u)
        oLayer.position = CGPoint(x: 62 * u, y: 24 * u)
        CATransaction.commit()
        let start = -3 * CGFloat.pi / 4
        let circle = UIBezierPath(arcCenter: CGPoint(x: 15 * u, y: 15 * u), radius: 15 * u,
                                  startAngle: start, endAngle: start + 2 * .pi, clockwise: true)
        for arc in [greenArc, inkArc] {
            arc.frame = oLayer.bounds
            arc.path = circle.cgPath
        }
        for shape in [mLayer, greenArc, inkArc] { shape.lineWidth = lineWidth }
    }

    /// Plays the animation. The M always draws itself (revealing a line isn't the motion Reduce Motion is for);
    /// the O only turns when Reduce Motion is off, since continuous spinning is exactly what that setting stops.
    func play() {
        let draw = CABasicAnimation(keyPath: "strokeEnd")
        draw.fromValue = 0
        draw.toValue = 1
        draw.duration = Self.drawDuration
        draw.timingFunction = CAMediaTimingFunction(name: .easeOut)
        mLayer.add(draw, forKey: "draw")

        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = 2 * CGFloat.pi
        spin.duration = Self.spinDuration
        spin.repeatCount = .infinity
        spin.isRemovedOnCompletion = false
        oLayer.add(spin, forKey: "spin")
    }

    /// Layers keep raw CGColors, so they're resolved again whenever light/dark mode changes.
    private func applyColors() {
        let ink = (inkColor ?? .app(.onSurface)).resolvedColor(with: traitCollection).cgColor
        let green = tintColor.resolvedColor(with: traitCollection).cgColor
        mLayer.strokeColor = ink
        inkArc.strokeColor = ink
        greenArc.strokeColor = green
    }
}
