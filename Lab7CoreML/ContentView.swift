
import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var selectedImage: UIImage?
    @State private var imageName: String = "—"
    @State private var predictions: [Prediction] = []
    @State private var latencyMs: Double = 0
    @State private var statusText: String = "Загрузка модели..."
    @State private var statusReady: Bool = false
    @State private var isLoading: Bool = false
    @State private var selectedPhoto: PhotosPickerItem?

    private let classifier = CoreMLClassifier()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Распознавание образов — Core ML")
                        .font(.title2).bold()
                        .foregroundColor(.white)
                    Text("Лабораторная работа №7 — iOS + Vision + MobileNetV2")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.85))
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 0.06, green: 0.09, blue: 0.16))
                .cornerRadius(16)

                VStack(alignment: .leading, spacing: 12) {
                    Text("1. Изображение").font(.headline)

                    if let img = selectedImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 260)
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    } else {
                        Text("Выберите изображение")
                            .frame(maxWidth: .infinity, minHeight: 220)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    }

                    HStack {
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label("Выбрать фото", systemImage: "photo")
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                        Button("Пример: beagle") { loadBundled(named: "cat") }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.gray.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        Button("Пример: цветок") { loadBundled(named: "flower") }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.gray.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .font(.footnote)

                    HStack {
                        Text("Файл: \(imageName)").font(.caption).foregroundColor(.secondary)
                        Spacer()
                        Text(latencyMs > 0 ? String(format: "Инференс: %.1f мс", latencyMs) : "Инференс: —")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 2)

                VStack(alignment: .leading, spacing: 12) {
                    Text("2. Результаты классификации (Top-3)").font(.headline)

                    Text(statusText)
                        .font(.caption).bold()
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(statusReady ? Color.green.opacity(0.18) : Color.yellow.opacity(0.25))
                        .cornerRadius(10)

                    if predictions.isEmpty {
                        Text("Ожидание результата...")
                            .font(.subheadline).foregroundColor(.secondary)
                    } else {
                        ForEach(Array(predictions.enumerated()), id: \.element.id) { idx, p in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("#\(idx + 1) \(p.label)").font(.subheadline).bold()
                                    Spacer()
                                    Text(String(format: "%.2f%%", p.confidence * 100))
                                        .font(.subheadline).bold()
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 5).fill(Color(.systemGray5))
                                        RoundedRectangle(cornerRadius: 5)
                                            .fill(LinearGradient(colors: [.blue, .green], startPoint: .leading, endPoint: .trailing))
                                            .frame(width: max(4, geo.size.width * CGFloat(p.confidence)))
                                    }
                                }
                                .frame(height: 10)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
            }
            .padding()
        }
        .background(Color(red: 0.93, green: 0.95, blue: 0.98).ignoresSafeArea())
        .onAppear {
            statusText = "Модель MobileNetV2 загружена и готова"
            statusReady = true
            handleLaunchArguments()
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    selectedImage = uiImage
                    imageName = "photo"
                    classify(uiImage)
                }
            }
        }
    }

    private func handleLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-autoTest") {
            if args.contains("flower") {
                loadBundled(named: "flower")
            } else {
                loadBundled(named: "cat")
            }
        }
    }

    private func loadBundled(named name: String) {
        if let uiImage = UIImage(named: name) {
            selectedImage = uiImage
            imageName = "\(name).jpg"
            classify(uiImage)
        } else {
            statusText = "Не найдено изображение \(name) в Assets"
        }
    }

    private func classify(_ image: UIImage) {
        isLoading = true
        statusText = "Анализ изображения..."
        predictions = []
        classifier.classify(image: image) { result in
            isLoading = false
            switch result {
            case .success(let (preds, ms)):
                predictions = preds
                latencyMs = ms
                statusText = "Модель MobileNetV2 выполнила инференс"
                statusReady = true
            case .failure(let err):
                statusText = "Ошибка: \(err.localizedDescription)"
                statusReady = false
            }
        }
    }
}
