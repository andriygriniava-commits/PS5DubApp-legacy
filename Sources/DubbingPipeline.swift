import Foundation
import CoreVideo

/// Головний пайплайн обробки в реальному часі (Pipeline).
/// З'єднує всі модулі: кадрування -> OCR -> переклад -> озвучка.
public class DubbingPipeline {
    
    private let cropper = RoICropper()
    private let ocr = OCRProcessor()
    private let translator = TranslationManager()
    private let synthesizer = AudioSynthesizer()
    
    private var isRunning = false
    private var lastRecognizedText = ""
    private var translationCooldown = false
    
    public init() {}
    
    public func start() {
        guard translator.hasApiKey() else {
            print("Помилка: API-ключ Gemini не налаштовано!")
            return
        }
        isRunning = true
        print("Пайплайн запущено успішно.")
    }
    
    public func stop() {
        isRunning = false
        synthesizer.stop()
        print("Пайплайн зупинено.")
    }
    
    /// Обробка кожного нового кадру відеоплейєра Remote Play
    public func processFrame(_ pixelBuffer: CVPixelBuffer) {
        guard isRunning, !translationCooldown else { return }
        
        // 1. Кадрування області субтитрів (RoI) для економії 90% ресурсів
        guard let croppedCGImage = cropper.cropSubtitleFrame(from: pixelBuffer) else { return }
        
        // 2. Розпізнавання тексту (OCR)
        ocr.recognizeText(from: croppedCGImage) { [weak self] recognizedText in
            guard let self = self, let text = recognizedText else { return }
            
            // Фільтрація дублікатів (щоб не перекладати один і той самий рядок постійно)
            if text == self.lastRecognizedText { return }
            self.lastRecognizedText = text
            self.translationCooldown = true
            
            print("Розпізнано текст: \(text)")
            
            // 3. Переклад через Gemini API (BYOK)
            self.translator.translate(text: text) { translatedText in
                guard let translation = translatedText else {
                    self.translationCooldown = false
                    return
                }
                
                print("Переклад: \(translation)")
                
                // 4. Синтез та виведення мови (TTS) у навушники
                self.synthesizer.speak(text: translation)
                
                // Пауза між репліками, щоб уникати спаму запитів
                DispatchQueue.global().asyncAfter(deadline: .now() + 1.5) {
                    self.translationCooldown = false
                }
            }
        }
    }
}
