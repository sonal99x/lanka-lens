import SwiftUI
import SwiftData
import MapKit

/// Screen 3 (pushed): details for one find. Double-tap the photo to favourite.
struct FindingDetailView: View {
    @Bindable var finding: Finding
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var heartBurst = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                hero
                    .onTapGesture(count: 2) { toggleFavourite() }

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(finding.name).font(.largeTitle.bold())
                        Label(finding.category.rawValue, systemImage: finding.category.symbol)
                            .foregroundStyle(finding.category.tint)
                        Text(finding.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    ConfidenceRing(value: finding.confidence, tint: finding.category.tint)
                }
                .cardStyle()

                Map(initialPosition: .region(MKCoordinateRegion(
                    center: finding.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)))) {
                    Marker(finding.name, systemImage: finding.category.symbol, coordinate: finding.coordinate)
                        .tint(finding.category.tint)
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .allowsHitTesting(false)
                .accessibilityLabel("Map showing where \(finding.name) was found")
            }
            .padding()
        }
        .background(Color.surface.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { toggleFavourite() } label: {
                    Image(systemName: finding.isFavourite ? "heart.fill" : "heart")
                        .symbolEffect(.bounce, value: finding.isFavourite)
                }
                .accessibilityLabel(finding.isFavourite ? "Remove from favourites" : "Add to favourites")

                Button(role: .destructive) {
                    context.delete(finding)
                    dismiss()
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete")
            }
        }
    }

    private var hero: some View {
        ZStack {
            if let data = finding.imageData, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    finding.category.tint.opacity(0.2)
                    Image(systemName: finding.category.symbol)
                        .font(.system(size: 80))
                        .foregroundStyle(finding.category.tint)
                }
            }
            Image(systemName: "heart.fill")
                .font(.system(size: 90))
                .foregroundStyle(.red)
                .scaleEffect(heartBurst ? 1 : 0.2)
                .opacity(heartBurst ? 1 : 0)
        }
        .frame(height: 260)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityHint("Double tap to favourite")
    }

    private func toggleFavourite() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            finding.isFavourite.toggle()
            heartBurst = finding.isFavourite
        }
        if finding.isFavourite {
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                withAnimation(.easeOut) { heartBurst = false }
            }
        }
    }
}
