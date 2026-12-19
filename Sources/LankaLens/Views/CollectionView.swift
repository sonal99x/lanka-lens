import SwiftUI
import SwiftData

/// Screen 2: searchable, filterable grid of saved finds.
struct CollectionView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Finding.date, order: .reverse) private var findings: [Finding]

    @State private var search = ""
    @State private var filter: FindingCategory?

    private var visible: [Finding] {
        findings.filter { finding in
            (filter == nil || finding.category == filter) &&
            (search.isEmpty || finding.name.localizedCaseInsensitiveContains(search))
        }
    }

    // Adaptive grid: as many columns as fit at 160pt, so it works on any device or orientation.
    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                Picker("Category", selection: $filter) {
                    Text("All").tag(FindingCategory?.none)
                    ForEach(FindingCategory.allCases) { category in
                        Text(category.rawValue).tag(FindingCategory?.some(category))
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if visible.isEmpty {
                    ContentUnavailableView(
                        findings.isEmpty ? "No finds yet" : "No matches",
                        systemImage: "leaf",
                        description: Text(findings.isEmpty
                                          ? "Scan something to start your collection."
                                          : "Try another search or category.")
                    )
                    .padding(.top, 60)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(visible) { finding in
                            NavigationLink(value: finding) {
                                FindingCell(finding: finding)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    withAnimation(.spring) { finding.isFavourite.toggle() }
                                } label: {
                                    Label(finding.isFavourite ? "Unfavourite" : "Favourite",
                                          systemImage: finding.isFavourite ? "heart.slash" : "heart")
                                }
                                Button(role: .destructive) {
                                    withAnimation { context.delete(finding) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .padding()
                }
            }
            .background(Color.surface.ignoresSafeArea())
            .navigationTitle("Collection")
            .navigationDestination(for: Finding.self) { FindingDetailView(finding: $0) }
            .searchable(text: $search, prompt: "Search finds")
            .animation(.snappy, value: visible.count)
        }
    }
}

private struct FindingCell: View {
    let finding: Finding

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                thumbnail
                    .frame(height: 110)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                if finding.isFavourite {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.red)
                        .padding(6)
                        .background(.thinMaterial, in: Circle())
                        .padding(6)
                }
            }
            Text(finding.name)
                .font(.headline)
                .lineLimit(1)
            Label(finding.category.rawValue, systemImage: finding.category.symbol)
                .font(.caption)
                .foregroundStyle(finding.category.tint)
        }
        .cardStyle(cornerRadius: 18)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(finding.name), \(finding.category.rawValue)")
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let data = finding.imageData, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            ZStack {
                finding.category.tint.opacity(0.2)
                Image(systemName: finding.category.symbol)
                    .font(.largeTitle)
                    .foregroundStyle(finding.category.tint)
            }
        }
    }
}
