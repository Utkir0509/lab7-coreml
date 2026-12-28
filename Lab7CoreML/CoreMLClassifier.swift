
import Foundation
import Vision
import CoreML
import UIKit

struct Prediction: Identifiable {
    let id = UUID()
    let label: String
    let confidence: Double
}

final class CoreMLClassifier {
    private var vnModel: VNCoreMLModel?

    init() {
        do {
            let config = MLModelConfiguration()
            let coreMLModel = try MobileNetV2(configuration: config)
            self.vnModel = try VNCoreMLModel(for: coreMLModel.model)
        } catch {
            print("Model load error: \(error)")
        }
    }

    func classify(image: UIImage, completion: @escaping (Result<([Prediction], Double), Error>) -> Void) {
        guard let vnModel = vnModel else {
            completion(.failure(NSError(domain: "CoreML", code: -1,
                                        userInfo: [NSLocalizedDescriptionKey: "VNCoreMLModel yuklanmadi"])))
            return
        }
        guard let cgImage = image.cgImage else {
            completion(.failure(NSError(domain: "CoreML", code: -2,
                                        userInfo: [NSLocalizedDescriptionKey: "cgImage mavjud emas"])))
            return
        }

        let start = CFAbsoluteTimeGetCurrent()
        let request = VNCoreMLRequest(model: vnModel) { request, error in
            let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000.0
            if let error = error {
                completion(.failure(error))
                return
            }
            let results = (request.results as? [VNClassificationObservation] ?? [])
                .prefix(3)
                .map { Prediction(label: $0.identifier, confidence: Double($0.confidence)) }
            completion(.success((Array(results), elapsed)))
        }
        request.imageCropAndScaleOption = .centerCrop

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                completion(.failure(error))
            }
        }
    }
}
