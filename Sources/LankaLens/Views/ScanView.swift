import SwiftUI
import SwiftData
import PhotosUI

/// Screen 1: pick or capture a photo, classify it on-device, and save the result.
struct ScanView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var viewModel = ScanViewModel(classifier: ClassifierFactory.make())
    @State private var location = LocationProvider()
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var saveCount = 0
    @State private var justSaved = false

    private var cameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        NavigationStack {
            ScrollView {
                // Adaptive layout: side by side on iPad / landscape, stacked on iPhone portrait.
                let layout = sizeClass == .regular
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
                    : AnyLayout(VStackLayout(spacing: 20))
                layout {
                    preview
                    VStack(spacing: 16) {
                        resultCard
                        actions
                    }
                }
                .padding()
            }
            .background(Color.surface.ignoresSafeArea())
            .navigationTitle("Scan")
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: viewModel.state)
            .sensoryFeedback(.success, trigger: saveCount)
            .overlay(alignment: .bottom) { savedToast }
            .onAppear { location.start() }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await viewModel.analyse(image)
                    }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in
                    Task { await viewModel.analyse(image) }
                }
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Pieces

    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [.brandGreen.opacity(0.25), .brandAmber.opacity(0.25)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            if let image = viewModel.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 56))
                        .symbolEffect(.pulse)
                    Text("Pick or take a photo of a street food or plant")
                        .font(.callout)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }
                .foregroundStyle(Color.brandGreen)
            }
            if viewModel.state == .analysing {
                Color.black.opacity(0.35)
                ProgressView("Analysing…")
                    .tint(.white)
                    .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: sizeClass == .regular ? 420 : 300)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityLabel(viewModel.image == nil ? "No photo selected" : "Selected photo")
    }

    @ViewBuilder
    private var resultCard: some View {
        switch viewModel.state {
        case .done:
            if let best = viewModel.best {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(best.label).font(.title2.bold())
                            Label(FindingCategory.classify(label: best.label).rawValue,
                                  systemImage: FindingCategory.classify(label: best.label).symbol)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        ConfidenceRing(value: best.confidence,
                                       tint: FindingCategory.classify(label: best.label).tint)
                    }
                    ForEach(viewModel.predictions.dropFirst()) { prediction in
                        HStack {
                            Text(prediction.label)
                            Spacer()
                            Text("\(Int(prediction.confidence * 100))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .font(.footnote)
                    }
                }
                .cardStyle()
                .transition(.move(edge: .bottom).combined(with: .opacity))
                if ClassifierFactory.isDemoMode {
                    Label("Demo mode: simulated result (the CI simulator has no ML hardware)",
                          systemImage: "info.circle")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .cardStyle()
                .transition(.opacity)
        default:
            EmptyView()
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if viewModel.state == .done {
                Button {
                    save()
                } label: {
                    Label("Save find", systemImage: "square.and.arrow.down.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("saveButton")
            }

            HStack {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Library", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                if cameraAvailable {
                    Button { showCamera = true } label: {
                        Label("Camera", systemImage: "camera.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .controlSize(.large)

            Button {
                loadSample()
            } label: {
                Label("Try a sample photo", systemImage: "wand.and.stars")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.brandAmber)
            .controlSize(.large)
            .accessibilityIdentifier("sampleButton")
        }
    }

    @ViewBuilder
    private var savedToast: some View {
        if justSaved {
            Label("Saved to your collection", systemImage: "checkmark.circle.fill")
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.thinMaterial, in: Capsule())
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - Actions

    private func loadSample() {
        guard let path = Bundle.main.path(forResource: "sample-banana", ofType: "jpg"),
              let image = UIImage(contentsOfFile: path) else { return }
        Task { await viewModel.analyse(image) }
    }

    private func save() {
        guard let finding = viewModel.makeFinding(at: location.current) else { return }
        context.insert(finding)
        try? context.save()
        saveCount += 1
        withAnimation(.spring) { justSaved = true }
        viewModel.reset()
        pickerItem = nil
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { justSaved = false }
        }
    }
}

/// UIKit camera wrapped for SwiftUI. Only presented when a camera exists.
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
