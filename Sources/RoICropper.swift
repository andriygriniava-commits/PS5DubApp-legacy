import Foundation
import CoreGraphics
import CoreVideo
import CoreImage

/// Адаптивний модуль кадрування області інтересу (RoI) з підтримкою сенсорної взаємодії.
/// Дозволяє користувачеві динамічно налаштовувати рамку субтитрів під конкретну гру.
public class RoICropper {
    
    public struct SubtitleRegion {
        public var x: CGFloat      // Відступ зліва (0.0 - 1.0)
        public var y: CGFloat      // Відступ знизу (0.0 - 1.0)
        public var width: CGFloat  // Ширина рамки (0.0 - 1.0)
        public var height: CGFloat // Висота рамки (0.0 - 1.0)
        
        public init(x: CGFloat = 0.1, y: CGFloat = 0.05, width: CGFloat = 0.8, height: CGFloat = 0.15) {
            self.x = max(0.0, min(x, 0.9))
            self.y = max(0.0, min(y, 0.9))
            self.width = max(0.1, min(width, 1.0 - self.x))
            self.height = max(0.05, min(height, 0.5))
        }
    }
    
    private var region: SubtitleRegion
    private let context = CIContext()
    
    public init(initialRegion: SubtitleRegion = SubtitleRegion()) {
        self.region = initialRegion
    }
    
    /// Оновлення координат рамки через сенсорну взаємодію (жести переміщення / зміни масштабу)
    public func updateRegion(translation: CGSize, scale: CGFloat, canvasSize: CGSize) {
        // Перераховуємо зміщення у відносні координати та оновлюємо рамку
        let dx = translation.width / canvasSize.width
        let dy = translation.height / canvasSize.height
        
        var newX = region.x - dx
        var newY = region.y + dy // інверсія через систему координат iOS
        var newWidth = region.width * scale
        var newHeight = region.height * scale
        
        self.region = SubtitleRegion(x: newX, y: newY, width: newWidth, height: newHeight)
    }
    
    /// Програмне встановлення точних меж рамки
    public func setRegion(_ newRegion: SubtitleRegion) {
        self.region = newRegion
    }
    
    public func getCurrentRegion() -> SubtitleRegion {
        return region
    }
    
    /// Вирізання кадру за поточними адаптивними координатами
    public func cropSubtitleFrame(from pixelBuffer: CVPixelBuffer) -> CGImage? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))
        
        let cropRect = CGRect(
            x: region.x * width,
            y: region.y * height,
            width: region.width * width,
            height: region.height * height
        )
        
        guard let cgImage = context.createCGImage(ciImage, from: cropRect) else {
            return nil
        }
        
        return cgImage
    }
}
