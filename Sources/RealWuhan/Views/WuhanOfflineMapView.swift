import SwiftUI
import MapKit
#if canImport(MapLibre)
import MapLibre
#endif

/// Offline vector map of Wuhan rendered from a bundled PMTiles archive.
///
/// The map is intentionally thin: it shows the city basemap plus one symbol
/// per place, and degrades to a plain canvas if the PMTiles resource is
/// missing (e.g. test bundles without the content folder).
///
/// Two complete Protomaps styles ship with the app (light and dark), together
/// with their glyphs and sprites, so the basemap renders with English labels
/// even with no network. Switching appearance swaps the whole style.
#if canImport(MapLibre)
struct WuhanOfflineMapView: UIViewRepresentable {
    let places: [Place]
    /// When set, the map opens centred on this place instead of the whole city.
    var focus: Place? = nil
    let onTapPlace: (Place) -> Void

    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero)
        mapView.styleURL = Self.styleURL(for: colorScheme)
        if let coord = focus?.coordinate {
            mapView.setCenter(
                CLLocationCoordinate2D(latitude: coord.latitude, longitude: coord.longitude),
                zoomLevel: 15.5,
                animated: false
            )
            context.coordinator.focusedPlaceId = focus?.id
        } else {
            mapView.setCenter(CLLocationCoordinate2D(latitude: 30.55, longitude: 114.32), zoomLevel: 11, animated: false)
        }
        // ODbL requires visible © OpenStreetMap attribution for the tileset.
        // Protomaps' style already carries the attribution string; keep the
        // native button so it stays on screen without custom UI.
        mapView.logoView.isHidden = true
        mapView.delegate = context.coordinator
        context.coordinator.colorScheme = colorScheme
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        context.coordinator.places = places
        context.coordinator.onTapPlace = onTapPlace
        context.coordinator.syncAnnotations(mapView)
        if let focus, focus.id != context.coordinator.focusedPlaceId, let coord = focus.coordinate {
            context.coordinator.focusedPlaceId = focus.id
            mapView.setCenter(
                CLLocationCoordinate2D(latitude: coord.latitude, longitude: coord.longitude),
                zoomLevel: 15.5,
                animated: false
            )
        }
        if context.coordinator.colorScheme != colorScheme {
            context.coordinator.colorScheme = colorScheme
            mapView.styleURL = Self.styleURL(for: colorScheme)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(places: places, onTapPlace: onTapPlace) }

    /// Bundled PMTiles archive. The content folder may be flattened into the
    /// bundle root or kept under a versioned directory depending on how the
    /// project is generated, so both layouts are checked.
    static func bundledPMTilesURL() -> URL? {
        if let direct = Bundle.main.url(forResource: "wuhan-core", withExtension: "pmtiles") {
            return direct
        }
        guard let root = Bundle.main.resourceURL,
              let entries = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        else { return nil }

        for entry in entries where entry.hasDirectoryPath && entry.lastPathComponent.hasPrefix("v") {
            let candidate = entry.appendingPathComponent("wuhan-core.pmtiles")
            if FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }

    /// Protomaps' own basemap style, generated for English labels in both
    /// themes (`scripts/map/wuhan-{light,dark}.json`). It ships 71 layers
    /// instead of the 11 hand-written ones and uses `name:en`, so the map
    /// matches the rest of this English-first app.
    ///
    /// Only the PMTiles path is substituted at runtime. Glyphs and sprites are
    /// already local `asset://` URLs resolved inside the app bundle, so the map
    /// stays readable with no network at all.
    ///
    /// MapLibre reads local archives only for the `pmtiles://file://<path>`
    /// scheme — `pmtiles://<path>` is parsed as a remote fetch and fails with
    /// "PMTiles header response has no data", which leaves the map blank.
    /// The bundled template already contains the `pmtiles://file://` prefix,
    /// so only the absolute path is substituted here.
    static func styleURL(for scheme: ColorScheme) -> URL? {
        let name = scheme == .dark ? "wuhan-dark" : "wuhan-light"
        guard let template = styleTemplate(named: name) else { return nil }
        guard let pmtiles = bundledPMTilesURL() else { return nil }
        let style = template.replacingOccurrences(
            of: "PLACEHOLDER_PMTILES_PATH",
            with: pmtiles.path
        )
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let url = dir.appendingPathComponent("\(name).json")
        try? style.data(using: .utf8)?.write(to: url)
        return url
    }

    static func styleTemplate(named name: String) -> String? {
        #if canImport(MapLibre)
        if let url = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "map") ??
            Bundle.main.url(forResource: name, withExtension: "json") {
            return try? String(contentsOf: url, encoding: .utf8)
        }
        #endif
        return nil
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        var places: [Place]
        var onTapPlace: (Place) -> Void
        var colorScheme: ColorScheme = .light
        var focusedPlaceId: String?
        private var placedIds = Set<String>()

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
    var focus: Place? = nil
    let onTapPlace: (Place) -> Void

    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif
