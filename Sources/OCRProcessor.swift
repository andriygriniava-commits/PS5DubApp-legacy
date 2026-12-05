import Foundation
import CoreGraphics
import Vision

/// Модуль розпізнавання тексту (OCR) на базі нативного Apple Vision Framework.
/// Працює локально на пристрої (Apple Neural Engine) з мінімальною затримкою.
public class OCRProcessor {
    
    private let textRecognitionRequest = VNRecognizeTextRequest()
    private let requestQueue = DispatchQueue(label: "com.ps5dub.ocrQueue", qos: .userInteractive)
    
    public init() {
        configureRequest()
    }
    
    private func configureRequest() {
        // Налаштування для максимальної точності та швидкості
        textRecognitionRequest.recognitionLevel = .accurate
        textRecognitionRequest.usesLanguageCorrection = true
        // Підтримувані мови (можна адаптувати під налаштування гри)
        textRecognitionRequest.recognitionLanguages = ["uk", "en", "ru"]
    }
    
    /// Синхронне розпізнавання тексту з вирізаного кадру субтитрів
    public func recognizeText(from cgImage: CGImage, completion: @escaping (String?) -> Void) {
        requestQueue.async {
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            do {
                try handler.perform([self.textRecognitionRequest])
                
                guard let observations = self.textRecognitionRequest.results else {
                    completion(nil)
                    return
                }
                
                // Збираємо розпізнані рядки в єдиний текст субтитрів
                let recognizedString = observations
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                completion(recognizedString.isEmpty ? nil : recognizedString)
                
            } catch {
                print("Помилка OCR: \(error.localizedDescription)")
                completion(nil)
            }
        }
    }
}
