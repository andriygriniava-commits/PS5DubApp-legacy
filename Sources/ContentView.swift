import SwiftUI

/// Головний контейнер додатку: об'єднує екран входу в PSN та екран озвучки.
public struct ContentView: View {
    
    @State private var selectedTab = 0
    @State private var apiKey: String = ""
    @State private var isRunning: Bool = false
    @State private var statusMessage: String = "Готово до запуску"
    @State private var subtitleRegion = RoICropper.SubtitleRegion(x: 0.1, y: 0.75, width: 0.8, height: 0.15)
    
    private let pipeline = DubbingPipeline()
    
    public init() {}
    
    public var body: some View {
        TabView(selection: $selectedTab) {
            // Вкладка 1: Підключення PSN
            PSNLoginView()
                .tabItem {
                    Label("PlayStation", systemImage: "gamecontroller.fill")
                }
                .tag(0)
            
            // Вкладка 2: Налаштування та Озвучка (Дубляж)
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack {
                    Spacer()
                    ZStack {
                        Color.gray.opacity(0.2).ignoresSafeArea()
                        InteractiveRoIView(region: $subtitleRegion)
                    }
                    .frame(height: 280)
                }
                
                VStack(spacing: 16) {
                    Text("Панель Озвучки")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    SecureField("Gemini API Key (BYOK)", text: $apiKey)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                        .onChange(of: apiKey) { newKey in
                            let manager = TranslationManager()
                            manager.setApiKey(newKey)
                        }
                    
                    Text(statusMessage)
                        .foregroundColor(.yellow)
                        .font(.subheadline)
                    
                    Spacer()
                    
                    Button(action: {
                        if isRunning {
                            pipeline.stop()
                            isRunning = false
                            statusMessage = "Зупинено"
                        } else {
                            pipeline.start()
                            isRunning = true
                            statusMessage = "Працює... Слухаємо субтитри"
                        }
                    }) {
                        Text(isRunning ? "ЗУПИНИТИ ОЗВУЧКУ" : "СТАРТ ОЗВУЧКИ")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isRunning ? Color.red : Color.blue)
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
                .padding(.top)
            }
            .tabItem {
                Label("Дубляж", systemImage: "mic.fill")
            }
            .tag(1)
        }
        .accentColor(.blue)
    }
}
