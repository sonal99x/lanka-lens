import SwiftUI
import SwiftData
import MapKit

/// Screen 3: every saved find pinned on a MapKit map of Sri Lanka.
struct MapScreen: View {
    @Query private var findings: [Finding]
    @State private var selected: Finding?
    @State private var position: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 7.8731, longitude: 80.7718),
            span: MKCoordinateSpan(latitudeDelta: 3.6, longitudeDelta: 3.6)
        )
    )

    var body: some View {
        NavigationStack {
            Map(position: $position) {
                ForEach(findings) { finding in
                    Annotation(finding.name, coordinate: finding.coordinate) {
                        Button { selected = finding } label: {
                            Image(systemName: finding.category.symbol)
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(finding.category.tint, in: Circle())
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                                .shadow(radius: 3)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(finding.name), \(finding.category.rawValue)")
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .mapControls { MapCompass(); MapScaleView() }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $selected) { FindingDetailView(finding: $0) }
            .overlay(alignment: .top) {
                Text("\(findings.count) finds pinned")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.top, 8)
            }
        }
    }
}
