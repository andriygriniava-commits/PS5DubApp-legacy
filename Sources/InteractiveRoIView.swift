import SwiftUI

/// Інтерактивний оверлей для налаштування рамки субтитрів пальцями (перетягування та масштабування).
public struct InteractiveRoIView: View {
    
    @Binding public var region: RoICropper.SubtitleRegion
    
    @State private var dragOffset: CGSize = .zero
    @State private var currentScale: CGFloat = 1.0
    
    public init(region: Binding<RoICropper.SubtitleRegion>) {
        self._region = region
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            
            ZStack {
                // Рамка субтитрів, яку можна рухати
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 2, dash: [6]))
                    .background(Color.green.opacity(0.15))
                    .frame(
                        width: region.width * size.width,
                        height: region.height * size.height
                    )
                    .position(
                        x: (region.x + region.width / 2) * size.width,
                        y: (region.y + region.height / 2) * size.height
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let dx = value.translation.width / size.width
                                let dy = value.translation.height / size.height
                                region.x = max(0.0, min(region.x + dx * 0.05, 1.0 - region.width))
                                region.y = max(0.0, min(region.y + dy * 0.05, 1.0 - region.height))
                            }
                    )
            }
        }
    }
}
