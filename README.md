# Aroundosaur

**Discover which dinosaurs roamed where you are standing.**

Aroundosaur is a Flutter app that puts real fossil data on an interactive map. It queries the [Paleobiology Database](https://paleobiodb.org/) for Dinosauria occurrences near your current location (or any place you search for) and drops custom dinosaur-paw icons on the exact dig sites — no fiction, just science.

---

## How it works

1. **Location** — on launch the app requests GPS permission and centres the map on your position.
2. **Fossil fetch** — a bounding-box query is sent to the PBDB REST API (`/data1.2/occs/list.json`) for all Mesozoic Dinosauria occurrences within ~1 000 km. Results are filtered to records that have a known family and valid coordinates.
3. **Map rendering** — [flutter\_map](https://pub.dev/packages/flutter_map) draws a CartoDB "Light" tile layer with a warm olive-green colour filter to match the prehistoric aesthetic. Up to 50 occurrences are shown as tappable paw-print markers.
4. **Taxon icons** — each marker uses a specific paw icon based on the taxon name or family (Tyrannosauridae, Stegosauridae, Ceratopsidae, etc.). Unknown taxa fall back to a generic herbivore paw.
5. **Detail sheet** — tapping a marker slides up a bottom sheet showing the taxon name, taxonomic classification (order / family / genus), coordinates, and a "Learn more" button linking to dinosaurpictures.org.
6. **Search** — a city search bar (powered by [Photon / Komoot](https://photon.komoot.io/)) lets you teleport the map to any location in the world and immediately fetch its local fossils.

---

## Tech stack

| Concern | Package |
|---|---|
| Maps | `flutter_map` + `latlong2` |
| Tile loading | `flutter_map_cancellable_tile_provider` |
| Geolocation | `geolocator` |
| HTTP | `http` |
| External links | `url_launcher` |
| Fossil data | [Paleobiology Database API](https://paleobiodb.org/data1.2/) |
| Geocoding | [Photon (Komoot)](https://photon.komoot.io/) |

---

## Getting started

### Prerequisites

- Flutter SDK ≥ 3.10 (`flutter --version`)
- An Android or iOS device / emulator with location services enabled

### Install & run

```bash
git clone https://github.com/your-username/aroundosaur_flutter.git
cd aroundosaur_flutter
flutter pub get
flutter run
```

### Permissions

The app needs location access at runtime. On Android this is declared in `AndroidManifest.xml`; on iOS in `Info.plist`. Both files are already configured — just accept the prompt when the app launches.

---

## Project structure

```
lib/
  main.dart                        # App entry point & theme
  models/
    dinosaur_occurrence.dart       # Data model + icon-selection logic
  screens/
    map_screen.dart                # Main (and only) screen
  services/
    paleobiodb_service.dart        # PBDB API client
    geocoding_service.dart         # Photon geocoding client
assets/
  icons/                           # Paw-print PNGs, one per dinosaur group
```

---

## Possible improvements

- **More icon variety** — the current set covers ~10 families. Many occurrences fall back to the generic herbivore paw. Adding icons for Sauropoda (e.g. Brachiosaurus silhouette), Ornithopoda, Pachycephalosauria, Spinosauridae, Oviraptoridae, and Pterosauria (technically not dinosaurs but in the same data) would make the map much more visually informative.
- **Richer taxon matching** — icon selection currently matches on exact `taxonName` strings and one family field. Extending it to check the full taxonomic order (`odl`) returned by PBDB would cover far more records correctly.
- **Adjustable search radius** — a slider or zoom-linked radius (instead of the fixed 1 000 km) would let users explore their immediate neighbourhood or an entire continent.
- **Geological time filter** — PBDB data spans the full Mesozoic (252–66 Ma). A period selector (Triassic / Jurassic / Cretaceous) would let users see how the dinosaur fauna changed over time.
- **Offline tile caching** — add `flutter_map_tile_caching` so previously visited regions work without a network connection.
- **Cluster markers** — at low zoom levels dozens of pins overlap. A marker-clustering plugin would keep the map readable worldwide.
- **Share a fossil site** — a share button on the detail sheet could deep-link to a specific occurrence so users can send discoveries to friends.
- **Web support** — the geocoding and PBDB services are already platform-agnostic; wiring up a web build would require only a CORS-friendly tile provider and adjusted location handling.
