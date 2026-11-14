import SwiftUI
import MapKit
#if canImport(MapLibre)
import MapLibre
#endif

/// Offline vector map of Wuhan rendered from a bundled PMTiles archive.
///
/// The map is intentionally thin: it shows the city basemap plus one symbol
/// per place, and degrades to a plain dark canvas if the PMTiles resource is
/// missing (e.g. test bundles without the content folder).
#if canImport(MapLibre)
struct WuhanOfflineMapView: UIViewRepresentable {
    let places: [Place]
    let onTapPlace: (Place) -> Void

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero)
        mapView.styleURL = Self.darkCanvasStyleURL()
        mapView.setCenter(CLLocationCoordinate2D(latitude: 30.55, longitude: 114.32), zoomLevel: 11, animated: false)
        mapView.logoView.isHidden = true
        mapView.attributionButton.isHidden = true
        mapView.delegate = context.coordinator
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        context.coordinator.places = places
        context.coordinator.onTapPlace = onTapPlace
        context.coordinator.syncAnnotations(mapView)
        context.coordinator.installPMTilesSourceIfNeeded(mapView)
    }

    func makeCoordinator() -> Coordinator { Coordinator(places: places, onTapPlace: onTapPlace) }

    /// Bundled PMTiles archive; keep the URL in one place.
    static func bundledPMTilesURL() -> URL? {
        Bundle.main.url(forResource: "wuhan-core", withExtension: "pmtiles", subdirectory: "content/v2026.08.08")
    }

    /// A minimal valid style JSON. The PMTiles source is added at runtime via
    /// `MLNVectorTileSource(configurationURLString:)` using the
    /// `pmtiles://<absolute-path>` scheme supported by MapLibre Native.
    static func darkCanvasStyleURL() -> URL? {
        let style = """
        {
          "version": 8,
          "name": "RealWuhan Offline Canvas",
          "sources": {},
          "layers": [
            { "id": "background", "type": "background", "paint": { "background-color": "#101012" } }
          ]
        }
        """
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let url = dir.appendingPathComponent("wuhan-style.json")
        try? style.data(using: .utf8)?.write(to: url)
        return url
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        var places: [Place]
        var onTapPlace: (Place) -> Void
        private var placedIds = Set<String>()
        private var sourceInstalled = false

        init(places: [Place], onTapPlace: @escaping (Place) -> Void) {
            self.places = places
            self.onTapPlace = onTapPlace
        }

        func syncAnnotations(_ mapView: MLNMapView) {
            let wanted = Set(places.map(\.id))
            guard wanted != placedIds else { return }
            placedIds = wanted
            if let existing = mapView.annotations as? [MLNPointAnnotation] {
                mapView.removeAnnotations(existing)
            }
            for place in places {
                guard let coord = place.coordinate else { continue }
                let point = MLNPointAnnotation()
                point.coordinate = CLLocationCoordinate2D(latitude: coord.latitude, longitude: coord.longitude)
                point.title = place.name
                point.subtitle = place.id
                mapView.addAnnotation(point)
            }
        }

        /// Adds the bundled PMTiles archive as a vector source once the style loads.
        func installPMTilesSourceIfNeeded(_ mapView: MLNMapView) {
            guard !sourceInstalled, let style = mapView.style else { return }
            sourceInstalled = true
            guard let pmtiles = WuhanOfflineMapView.bundledPMTilesURL() else { return }
            let config = "pmtiles://" + pmtiles.path
            let source = MLNVectorTileSource(identifier: "wuhan-offline", configurationURLString: config)
            style.addSource(source)
        }

        func mapView(_ mapView: MLNMapView, didSelect annotation: MLNAnnotation) {
            guard let id = annotation.subtitle,
                  let place = places.first(where: { $0.id == id }) else { return }
            onTapPlace(place)
        }
    }
}

#else
/// Fallback when MapLibre is unavailable (e.g. `swift test` on macOS runners).
struct WuhanOfflineMapView: UIViewRepresentable {
    let places: [Place]
    let onTapPlace: (Place) -> Void

    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif
