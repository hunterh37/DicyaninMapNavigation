# DicyaninMapNavigation

Immersive walking navigation for visionOS: real WGS84 geo routes rendered as an accurate vector map-line overlay in RealityKit, with an optimized ECS driving turn markers, direction flow, and live route progress.

Features:
- WGS84 geodesics: haversine distance, bearings, destination points.
- Local ENU tangent-plane projection into RealityKit space (+X east, -Z north, +Y up), centimeter-consistent within walking range.
- Route pipeline: validation, Douglas-Peucker simplification, uniform resampling, mitered ribbon mesh extrusion with arc-length UVs for dash/chevron shaders.
- Automatic maneuver detection (slight/normal/sharp left/right, U-turn) with generated instructions.
- Monotonic route tracking: snapped position, distance traveled/remaining, off-route and arrival detection, GPS-glitch resistant.
- ECS: `RouteLineComponent`, `ChevronFlowComponent`, `ManeuverMarkerComponent` updated by `ManeuverMarkerSystem` and `ChevronFlowSystem` (single query each, no per-frame allocations).

## Setup

```swift
import DicyaninMapNavigation

@State private var navigation = MapNavigationManager()

RealityView { content in
    content.add(navigation.rootEntity)
    // Align rootEntity so local map north (-Z) matches true north,
    // e.g. from a compass-heading world anchor.
}

// Start a route from geo coordinates (e.g. a MapKit walking route polyline).
try navigation.startNavigation(coordinates: routeCoordinates)

// Feed position updates (device translation in root space, or geo):
navigation.updateUserPosition(deviceTranslation)
navigation.updateUserLocation(GeoCoordinate(latitude: lat, longitude: lon))

// Observe progress:
if let p = navigation.progress {
    print(p.upcomingStep?.instruction ?? "", p.distanceToUpcomingStep)
}
```

## Rendering options

```swift
var options = RouteRenderOptions()
options.lineWidth = 0.3          // meters
options.resampleSpacing = 0.5    // vertex density along the line
options.showManeuverMarkers = true
options.showDestinationPin = true
let navigation = MapNavigationManager(renderOptions: options)
```

Line, marker, and pin colors come from `RouteColor` (`routeBlue`, `maneuverYellow`, `destinationRed`).

## Core types

- `GeoCoordinate`: WGS84 point, geodesic math.
- `MapProjection`: geo <-> local ENU meters.
- `Route` / `RouteStep`: immutable route with derived local geometry and maneuvers.
- `RouteTracker` / `RouteProgress`: live progress against a route.
- `Polyline`, `RibbonGeometry`: pure geometry, rendering-agnostic and fully unit tested.

## Tests

```
swift test
```

75 tests cover geodesics, projection round-trips, polyline math, maneuver classification, route tracking (including hairpin and GPS-glitch cases), ribbon mesh geometry, and manager lifecycle.

## License

MIT
