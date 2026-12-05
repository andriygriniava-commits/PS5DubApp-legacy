import SwiftUI

/// Інтерактивний оверлей рамки субтитрів: перетягування рамки та зміна ширини і висоти за кутову ручку.
public struct InteractiveRoIView: View {
    
    @Binding public var region: RoICropper.SubtitleRegion
    
    @State private var moveStart: RoICropper.SubtitleRegion? = nil
    @State private var resizeStart: RoICropper.SubtitleRegion? = nil
    
    public init(region: Binding<RoICropper.SubtitleRegion>) {
        self._region = region
    }
    
    private func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
        return max(low, min(value, high))
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let frameWidth = region.width * size.width
            let frameHeight = region.height * size.height
            let centerX = (region.x + region.width / 2) * size.width
            let centerY = (region.y + region.height / 2) * size.height
            
            ZStack {
                // Сама рамка: перетягування змінює позицію
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 2, dash: [6]))
                    .background(Color.green.opacity(0.15))
                    .frame(width: frameWidth, height: frameHeight)
                    .position(x: centerX, y: centerY)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if moveStart == nil { moveStart = region }
                                guard let start = moveStart else { return }
                                region.x = clamp(start.x + value.translation.width / size.width, 0.0, 1.0 - start.width)
                                region.y = clamp(start.y + value.translation.height / size.height, 0.0, 1.0 - start.height)
                            }
                            .onEnded { _ in moveStart = nil }
                    )
                
                // Ручка в правому нижньому куті: змінює ширину та висоту
                Circle()
                    .fill(Color.green)
                    .frame(width: 28, height: 28)
                    .position(x: (region.x + region.width) * size.width,
                              y: (region.y + region.height) * size.height)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if resizeStart == nil { resizeStart = region }
                                guard let start = resizeStart else { return }
                                region.width = clamp(start.width + value.translation.width / size.width, 0.1, 1.0 - start.x)
                                region.height = clamp(start.height + value.translation.height / size.height, 0.05, 1.0 - start.y)
                            }
                            .onEnded { _ in resizeStart = nil }
                    )
            }
        }
    }
}
