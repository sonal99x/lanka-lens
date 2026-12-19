# Lanka Lens + Quiz Night

SE4041 Mobile Application Design and Development, Assignment 02 (individual).

| Part | App | Platform | Emerging tech |
|---|---|---|---|
| A | **Lanka Lens**: identify Sri Lankan street food and plants with the camera and pin them on a map | iOS 17+ | Vision / on-device ML (`VNClassifyImageRequest`), MapKit, CoreLocation |
| B | **Quiz Night**: family trivia for the living-room TV, passing the Siri Remote around | tvOS 17+ | Focus engine, Siri Remote interaction |

## Architecture
- SwiftUI, MVVM with the Observation framework (`@Observable`).
- SwiftData for persistence (`Finding`, with `.externalStorage` photos).
- `NavigationStack` per tab, value-based navigation (`navigationDestination`).
- `ImageClassifying` protocol so ML can be mocked in unit tests.
- Custom `CardStyle` ViewModifier and `ConfidenceRing` component; adaptive grid and `AnyLayout` for iPad/landscape; Dark Mode colours; Dynamic Type via system fonts.

## Building (no local Mac needed)
The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen).
GitHub Actions (`.github/workflows/ci.yml`) builds, runs unit and UI tests on simulators, and records demo videos
(`demo-ios.mp4`, `demo-tvos.mp4`) as workflow artifacts.

On a Mac:
```
brew install xcodegen
xcodegen generate
open LankaLens.xcodeproj
```
Pick the `LankaLens` or `QuizNightTV` scheme and run. Launch with `-uiTesting` for seeded demo data.

## Tests
- Unit: `Tests/LankaLensTests` (category mapping, view model, SwiftData round trip)
- UI: `Tests/LankaLensUITests`, `Tests/QuizNightTVUITests`

## Third-party material
- `sample-banana.jpg`: "Banana-Single.jpg" from Wikimedia Commons (public domain).
- XcodeGen (MIT) is used only as a build tool.

## AI assistance
See [AI-USAGE.md](AI-USAGE.md).
