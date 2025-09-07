import SwiftUI
import MapKit

/// MKMapView with optional rectangle-draw mode controlled by `isDrawing`.
/// - When isDrawing == true: dragging draws a rectangle (map pan/zoom disabled).
/// - Tap clears the selection (only in draw mode).
struct RectDrawingMapView: UIViewRepresentable {
    @Binding var southWest: CLLocationCoordinate2D?
    @Binding var northEast: CLLocationCoordinate2D?
    @Binding var isDrawing: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
        map.delegate = context.coordinator
        map.mapType = .standard
        map.isRotateEnabled = false
        map.showsUserLocation = false

        // Default region (Bulgaria-ish)
        let center = CLLocationCoordinate2D(latitude: 42.7339, longitude: 25.4858)
        let region = MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 3.0, longitudeDelta: 3.0))
        map.setRegion(region, animated: false)

        // Gestures
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.minimumNumberOfTouches = 1
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        map.addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.numberOfTapsRequired = 1
        tap.cancelsTouchesInView = false
        map.addGestureRecognizer(tap)

        context.coordinator.mapView = map
        context.coordinator.panGR = pan
        context.coordinator.tapGR = tap

        // Apply initial mode
        applyDrawingMode(on: map, isDrawing: isDrawing, coordinator: context.coordinator)

        return map
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        // Toggle gesture/map behaviors when draw mode changes
        applyDrawingMode(on: uiView, isDrawing: isDrawing, coordinator: context.coordinator)
    }

    private func applyDrawingMode(on map: MKMapView, isDrawing: Bool, coordinator: Coordinator) {
        map.isScrollEnabled = !isDrawing
        map.isZoomEnabled = !isDrawing
        coordinator.panGR?.isEnabled = isDrawing
        coordinator.tapGR?.isEnabled = isDrawing
    }

    // MARK: - Coordinator
    final class Coordinator: NSObject, MKMapViewDelegate {
        let parent: RectDrawingMapView
        weak var mapView: MKMapView?
        weak var panGR: UIPanGestureRecognizer?
        weak var tapGR: UITapGestureRecognizer?

        private var startCoord: CLLocationCoordinate2D?
        private var currentOverlay: MKPolygon?

        init(_ parent: RectDrawingMapView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, let map = mapView else { return }
            clearOverlay(on: map)
            startCoord = nil
            parent.southWest = nil
            parent.northEast = nil
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let map = mapView else { return }
            let point = gesture.location(in: map)
            let coord = map.convert(point, toCoordinateFrom: map)

            switch gesture.state {
            case .began:
                startCoord = coord
                clearOverlay(on: map)

            case .changed:
                guard let start = startCoord else { return }
                drawRect(from: start, to: coord, on: map, commit: false)

            case .ended, .cancelled, .failed:
                guard let start = startCoord else { return }
                drawRect(from: start, to: coord, on: map, commit: true)
                startCoord = nil

            default:
                break
            }
        }

        private func drawRect(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D, on map: MKMapView, commit: Bool) {
            let sw = CLLocationCoordinate2D(latitude: min(a.latitude, b.latitude), longitude: min(a.longitude, b.longitude))
            let ne = CLLocationCoordinate2D(latitude: max(a.latitude, b.latitude), longitude: max(a.longitude, b.longitude))
            let nw = CLLocationCoordinate2D(latitude: ne.latitude, longitude: sw.longitude)
            let se = CLLocationCoordinate2D(latitude: sw.latitude, longitude: ne.longitude)

            let coords = [sw, nw, ne, se, sw]

            clearOverlay(on: map)

            let polygon = MKPolygon(coordinates: coords, count: coords.count)
            map.addOverlay(polygon)
            currentOverlay = polygon

            if commit {
                parent.southWest = sw
                parent.northEast = ne
            }
        }

        private func clearOverlay(on map: MKMapView) {
            if let overlay = currentOverlay {
                map.removeOverlay(overlay)
                currentOverlay = nil
            }
        }

        // MARK: MKMapViewDelegate
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polygon = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: polygon)
                r.strokeColor = UIColor.systemBlue
                r.lineWidth = 2
                r.fillColor = UIColor.systemBlue.withAlphaComponent(0.18)
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
