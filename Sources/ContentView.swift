import SwiftUI

/// Головний контейнер додатку з трьома вкладками: PSN, Прев'ю RoI (3-тя вкладка) та Дубляж.
public struct ContentView: View {
    
    @State private var selectedTab = 0
    @State private var apiKey: String = ""
    @State private var keyStatusMessage: String = "Ключ не перевірено"
    @State private var isKeyValid: Bool = false
    @State private var isRunning: Bool = false
    @State private var statusMessage: String = "Готово до запуску"
    @State private var subtitleRegion = RoICropper.SubtitleRegion(x: 0.1, y: 0.75, width: 0.8, height: 0.15)
    
    private let pipeline = DubbingPipeline()
    private let translationManager = TranslationManager()
    
    public init() {}
    
    public var body: some View {
        TabView(selection: $selectedTab) {
            // Вкладка 1: Обліковий запис PSN
            PSNLoginView()
                .tabItem {
                    Label("PlayStation", systemImage: "gamecontroller.fill")
                }
                .tag(0)
            
            // Вкладка 2: Панель Озвучки (Дубляж)
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 16) {
                    Text("Панель Озвучки")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    // Поле ключа та кнопка перевірки
                    VStack(alignment: .leading, spacing: 6) {
                        SecureField("Gemini API Key (BYOK)", text: $apiKey)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .onChange(of: apiKey) { newKey in
                                translationManager.setApiKey(newKey)
                            }
                        
                        HStack {
                            Button("Перевірити ключ") {
                                keyStatusMessage = "Перевірка..."
                                translationManager.validateApiKey { isValid, message in
                                    DispatchQueue.main.async {
                                        isKeyValid = isValid
                                        keyStatusMessage = message
                                    }
                                }
                            }
                            .font(.caption)
                            .buttonStyle(.borderedProminent)
                            
                            Spacer()
                            
                            Text(keyStatusMessage)
                                .foregroundColor(isKeyValid ? .green : .orange)
                                .font(.caption)
                        }
                    }
                    .padding(.horizontal)
                    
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
                            guard isKeyValid else {
                                statusMessage = "Помилка: перевірте ключ Gemini!"
                                return
                            }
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
                            .background(isRunning ? Color.red : (isKeyValid ? Color.blue : Color.gray))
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
            
            // Вкладка 3: Прев'ю та налаштування RoI (Зона зчитування екрана)
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 16) {
                    Text("Налаштування RoI (Зона зчитування)")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Перетягніть зелену рамку на область появи субтитрів у грі:")
                        .foregroundColor(.gray)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    ZStack {
                        Color.gray.opacity(0.15)
                            .border(Color.blue, width: 1)
                        
                        // Симуляція екрану гри з інтерактивною рамкою
                        VStack {
                            Spacer()
                            Text("Тут з'являтимуться ігрові субтитри")
                                .foregroundColor(.white.opacity(0.6))
                                .font(.caption)
                            Spacer().frame(height: 40)
                        }
                        
                        InteractiveRoIView(region: $subtitleRegion)
                    }
                    .frame(height: 400)
                    .cornerRadius(16)
                    .padding(.horizontal)
                    
                    Text("RoI: X \(Int(subtitleRegion.x * 100))%, Y \(Int(subtitleRegion.y * 100))%, ширина \(Int(subtitleRegion.width * 100))%, висота \(Int(subtitleRegion.height * 100))%")
                        .foregroundColor(.green)
                        .font(.caption)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Ширина рамки")
                            .foregroundColor(.gray)
                            .font(.caption)
                        Slider(value: $subtitleRegion.width, in: 0.1...max(0.11, 1.0 - subtitleRegion.x))
                        
                        Text("Висота рамки")
                            .foregroundColor(.gray)
                            .font(.caption)
                        Slider(value: $subtitleRegion.height, in: 0.05...max(0.06, 1.0 - subtitleRegion.y))
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
                .padding(.top)
            }
            .tabItem {
                Label("Кадрування", systemImage: "viewfinder")
            }
            .tag(2)
        }
        .accentColor(.blue)
    }
}
