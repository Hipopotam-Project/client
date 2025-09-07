import SwiftUI
import MapKit

struct LiveMapView: UIViewRepresentable {
    @ObservedObject var location: LocationManager
    var annotations: [FIRMSAnnotation]

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
        map.delegate = context.coordinator
        map.mapType = .standard
        map.showsUserLocation = true
        map.userTrackingMode = .none              // do NOT auto-follow
        map.showsCompass = true
        map.showsScale = true
        map.isRotateEnabled = true
        map.isPitchEnabled = true

        // Register default marker views for singles and clusters
        map.register(
            MKMarkerAnnotationView.self,
            forAnnotationViewWithReuseIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier
        )
        map.register(
            MKMarkerAnnotationView.self,
            forAnnotationViewWithReuseIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier
        )
        return map
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        // Center on user ONCE
        if !context.coordinator.didCenter, let loc = location.lastLocation {
            context.coordinator.didCenter = true
            uiView.setRegion(
                MKCoordinateRegion(
                    center: loc.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                ),
                animated: true
            )
        }

        // ---- DIFF UPDATE (no mass remove/add) ----
        let incomingById = Dictionary(uniqueKeysWithValues: annotations.map { ($0.id, $0) })
        let incomingIds = Set(incomingById.keys)
        let currentIds = Set(context.coordinator.keyToAnn.keys)

        // remove
        let toRemove = currentIds.subtracting(incomingIds)
        if !toRemove.isEmpty {
            let anns = toRemove.compactMap { context.coordinator.keyToAnn[$0] }
            uiView.removeAnnotations(anns)
            toRemove.forEach { context.coordinator.keyToAnn.removeValue(forKey: $0) }
        }
        // add
        let toAdd = incomingIds.subtracting(currentIds)
        if !toAdd.isEmpty {
            let anns = toAdd.compactMap { incomingById[$0] }
            uiView.addAnnotations(anns)
            for a in anns { context.coordinator.keyToAnn[a.id] = a }
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var didCenter = false
        var keyToAnn: [String: FIRMSAnnotation] = [:]

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }

            // CLUSTER VIEW (red marker with count)
            if let cluster = annotation as? MKClusterAnnotation {
                guard let v = mapView.dequeueReusableAnnotationView(
                    withIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier,
                    for: cluster
                ) as? MKMarkerAnnotationView else { return nil }
                v.markerTintColor = .systemRed
                v.glyphText = "\(cluster.memberAnnotations.count)"  // show count
                v.titleVisibility = .hidden
                v.subtitleVisibility = .hidden
                v.displayPriority = .required
                return v
            }

            // SINGLE VIEW (red marker with white flame glyph)
            if let ann = annotation as? FIRMSAnnotation {
                guard let v = mapView.dequeueReusableAnnotationView(
                    withIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier,
                    for: ann
                ) as? MKMarkerAnnotationView else { return nil }
                v.clusteringIdentifier = "fire"
                v.markerTintColor = .systemRed
                v.glyphTintColor = .white
                v.glyphImage = UIImage(systemName: "flame.fill")
                v.titleVisibility = .adaptive
                v.subtitleVisibility = .hidden
                v.displayPriority = .defaultLow     // prefer clustering
                return v
            }
            return nil
        }
    }
}
