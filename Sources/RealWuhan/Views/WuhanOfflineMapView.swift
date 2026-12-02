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
/// Two style palettes ship with the app: a light canvas for light mode and a
/// dark canvas for dark mode. The bundled `wuhan-map-style.json` holds the
/// layer structure with `__token__` colour placeholders, so switching
/// appearance only swaps the palette instead of duplicating the whole style.
#if canImport(MapLibre)
struct WuhanOfflineMapView: UIViewRepresentable {
    let places: [Place]
    let onTapPlace: (Place) -> Void

    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero)
        mapView.styleURL = Self.styleURL(for: colorScheme)
        mapView.setCenter(CLLocationCoordinate2D(latitude: 30.55, longitude: 114.32), zoomLevel: 11, animated: false)
        mapView.logoView.isHidden = true
        mapView.attributionButton.isHidden = true
        mapView.delegate = context.coordinator
        context.coordinator.colorScheme = colorScheme
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        context.coordinator.places = places
        context.coordinator.onTapPlace = onTapPlace
        context.coordinator.syncAnnotations(mapView)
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

    /// Full basemap style for the bundled PMTiles archive (roads, water, land,
    /// buildings, labels). The template lives in scripts/wuhan-map-style.json;
    /// the PMTiles path and the palette tokens are substituted here, then the
    /// result is written to the caches directory so MapLibre can load it from a
    /// file URL.
    ///
    /// MapLibre reads local archives only for the `pmtiles://file://<path>`
    /// scheme — `pmtiles://<path>` is parsed as a remote fetch and fails with
    /// "PMTiles header response has no data", which leaves the map blank.
    static func styleURL(for scheme: ColorScheme) -> URL? {
        guard let template = Self.styleTemplate() else { return nil }
        guard let pmtiles = bundledPMTilesURL() else { return nil }
        let palette = MapPalette.forScheme(scheme)
        var style = template.replacingOccurrences(of: "PLACEHOLDER_PMTILES_PATH", with: "file://" + pmtiles.path)
        for (token, hex) in palette.tokens {
            style = style.replacingOccurrences(of: token, with: hex)
        }
        let name = scheme == .dark ? "wuhan-style-dark.json" : "wuhan-style-light.json"
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let url = dir.appendingPathComponent(name)
        try? style.data(using: .utf8)?.write(to: url)
        return url
    }

    /// Colour values for the `__token__` placeholders in the style template.
    /// Light and dark follow the same roles as `DesignSystem` so the map sits on
    /// the same canvas as the rest of the app.
    struct MapPalette {
        let background: String
        let water: String
        let landcover: String
        let park: String
        let urban: String
        let building: String
        let buildingEdge: String
        let roadMinor: String
        let roadSecondary: String
        let roadPrimary: String
        let label: String
        let labelHalo: String
        let poiLabel: String

        var tokens: [String: String] {
            [
                "__bg__": background,
                "__water__": water,
                "__landcover__": landcover,
                "__park__": park,
                "__urban__": urban,
                "__building__": building,
                "__building_edge__": buildingEdge,
                "__road_minor__": roadMinor,
                "__road_secondary__": roadSecondary,
                "__road_primary__": roadPrimary,
                "__label__": label,
                "__label_halo__": labelHalo,
                "__poi_label__": poiLabel,
            ]
        }

        static func forScheme(_ scheme: ColorScheme) -> MapPalette {
            scheme == .dark ? .dark : .light
        }

        static let dark = MapPalette(
            background: "#0E0F11",
            water: "#12222E",
            landcover: "#14201A",
            park: "#16241C",
            urban: "#17181B",
            building: "#1E2024",
            buildingEdge: "#26282E",
            roadMinor: "#2A2D33",
            roadSecondary: "#3A3E46",
            roadPrimary: "#4A505C",
            label: "#9BA0A8",
            labelHalo: "#0E0F11",
            poiLabel: "#7E848D"
        )

        /// Paper-like basemap that matches the light canvas (#F7F4EE) instead of
        /// punching a dark hole through it. Labels clear WCAG AA on #F4F1EB.
        static let light = MapPalette(
            background: "#F4F1EB",
            water: "#C9DCD8",
            landcover: "#E6EBDD",
            park: "#DCE6D7",
            urban: "#EFEBE3",
            building: "#E7E1D6",
            buildingEdge: "#D9D2C4",
            roadMinor: "#FBF8F2",
            roadSecondary: "#FFFFFF",
            roadPrimary: "#EFE0CA",
            label: "#3D3B36",
            labelHalo: "#F4F1EB",
            poiLabel: "#5C594F"
        )
    }

    static func styleTemplate() -> String? {
        #if canImport(MapLibre)
        if let url = Bundle.main.url(forResource: "wuhan-map-style", withExtension: "json", subdirectory: "scripts") ??
            Bundle.main.url(forResource: "wuhan-map-style", withExtension: "json") {
            return try? String(contentsOf: url, encoding: .utf8)
        }
        #endif
        return nil
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        var places: [Place]
        var onTapPlace: (Place) -> Void
        var colorScheme: ColorScheme = .light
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
    let onTapPlace: (Place) -> Void

    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif
