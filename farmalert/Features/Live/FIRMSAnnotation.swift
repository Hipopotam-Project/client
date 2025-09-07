import Foundation
import MapKit

final class FIRMSAnnotation: NSObject, MKAnnotation {
    let id: String
    let point: FIRMSPoint
    let coordinate: CLLocationCoordinate2D
    var title: String? { "Пожар (VIIRS)" }
    var subtitle: String? {
        let frp = point.frp.map { String(format: "FRP %.1f", $0) } ?? ""
        return [frp, "\(point.acq_date) \(point.acq_time)"]
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    init(point: FIRMSPoint) {
        self.point = point
        self.coordinate = point.coordinate
        self.id = String(format: "%.5f,%.5f,%@,%@", point.latitude, point.longitude, point.acq_date, point.acq_time)
        super.init()
    }
}

/// Еднаква огнена иконка (без pin) + clustering
final class FireImageAnnotationView: MKAnnotationView {
    static let reuseID = "FireImageAnnotationView"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        setup()
    }
    required init?(coder: NSCoder) { super.init(coder: coder); setup() }

    private func setup() {
        clusteringIdentifier = "fire"        // събирай в клъстери
        displayPriority = .defaultLow        // предпочитай клъстер пред единичен
        collisionMode = .circle

        image = makeFlame()
        tintColor = .clear                   // забраняваме template оцветяване
        tintAdjustmentMode = .normal
        centerOffset = .zero
    }

    private func makeFlame() -> UIImage? {
        // Палитра с „огнени“ цветове, ако е налична; запас: оранжева моно-иконка
        if #available(iOS 15.0, *) {
            let palette = UIImage.SymbolConfiguration(paletteColors: [.systemRed, .systemOrange, .systemYellow])
            let base = UIImage.SymbolConfiguration(pointSize: 22, weight: .bold)
            let cfg = base.applying(palette)
            return UIImage(systemName: "flame.fill", withConfiguration: cfg)?
                .withRenderingMode(.alwaysOriginal)
        } else {
            let cfg = UIImage.SymbolConfiguration(pointSize: 22, weight: .bold)
            return UIImage(systemName: "flame.fill", withConfiguration: cfg)?
                .withTintColor(.systemOrange, renderingMode: .alwaysOriginal)
        }
    }
}

/// Клъстер с число вътре (динамичен размер)
final class FireClusterView: MKAnnotationView {
    static let reuseID = "FireClusterView"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        setup()
    }
    required init?(coder: NSCoder) { super.init(coder: coder); setup() }

    private func setup() {
        collisionMode = .circle
        displayPriority = .defaultHigh
    }

    override var annotation: MKAnnotation? {
        willSet {
            guard let cluster = newValue as? MKClusterAnnotation else { return }
            image = makeClusterImage(count: cluster.memberAnnotations.count)
        }
    }

    private func makeClusterImage(count: Int) -> UIImage {
        let diameter: CGFloat
        let fontSize: CGFloat
        switch count {
        case 0..<10:    diameter = 28; fontSize = 14
        case 10..<50:   diameter = 34; fontSize = 16
        default:        diameter = 40; fontSize = 18
        }

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        return renderer.image { _ in
            let rect = CGRect(origin: .zero, size: CGSize(width: diameter, height: diameter))
            let color: UIColor = (count >= 50) ? .systemRed : (count >= 10 ? .systemOrange : .systemYellow)
            color.setFill()
            UIBezierPath(ovalIn: rect).fill()

            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white,
                .font: UIFont.boldSystemFont(ofSize: fontSize)
            ]
            let text = "\(count)" as NSString
            let size = text.size(withAttributes: attrs)
            let p = CGPoint(x: (rect.width - size.width)/2, y: (rect.height - size.height)/2)
            text.draw(at: p, withAttributes: attrs)
        }
    }
}
