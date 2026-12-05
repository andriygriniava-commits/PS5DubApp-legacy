import SwiftUI

/// Модель екрана: виконує 4 етапи підключення до PSN по черзі й зупиняється на першій помилці.
@MainActor
final class PSNLoginViewModel: ObservableObject {
    
    struct Stage: Identifiable {
        let id: Int
        let title: String
        var state: StageState
    }
    
    @Published var stages: [Stage] = PSNLoginViewModel.freshStages()
    @Published var isBusy: Bool = false
    @Published var isConnected: Bool = false
    
    private let auth = PSNAuthManager()
    
    static func freshStages() -> [Stage] {
        return [
            Stage(id: 0, title: "Формат токена NPSSO", state: .pending),
            Stage(id: 1, title: "Доступ до серверів Sony", state: .pending),
            Stage(id: 2, title: "Перевірка токена в Sony", state: .pending),
            Stage(id: 3, title: "Отримання доступу до PSN", state: .pending)
        ]
    }
    
    private func set(_ index: Int, _ state: StageState) {
        stages[index].state = state
    }
    
    func connect(npsso: String) async {
        guard !isBusy else { return }
        isBusy = true
        isConnected = false
        stages = PSNLoginViewModel.freshStages()
        
        // Етап 1
        set(0, .running)
        if let error = auth.validateNpssoFormat(npsso) {
            set(0, .failed(error))
            isBusy = false
            return
        }
        set(0, .ok)
        
        // Етап 2
        set(1, .running)
        if let error = await auth.checkReachability() {
            set(1, .failed(error))
            isBusy = false
            return
        }
        set(1, .ok)
        
        // Етап 3
        set(2, .running)
        let result = await auth.exchangeNpsso(npsso)
        guard let code = result.code else {
            set(2, .failed(result.error ?? "Невідома помилка"))
            isBusy = false
            return
        }
        set(2, .ok)
        
        // Етап 4
        set(3, .running)
        if let error = await auth.exchangeCode(code) {
            set(3, .failed(error))
            isBusy = false
            return
        }
        set(3, .ok)
        
        isConnected = true
        isBusy = false
    }
}

/// Екран підключення до PlayStation Network через токен NPSSO.
public struct PSNLoginView: View {
    
    @StateObject private var model = PSNLoginViewModel()
    @State private var npsso: String = ""
    
    public init() {}
    
    @ViewBuilder
    private func line(for stage: PSNLoginViewModel.Stage) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            switch stage.state {
            case .pending:
                Text("⚪️ \(stage.title)").foregroundColor(.gray)
            case .running:
                Text("⏳ \(stage.title)...").foregroundColor(.yellow)
            case .ok:
                Text("✅ \(stage.title)").foregroundColor(.green)
            case .failed(let message):
                Text("❌ \(stage.title)").foregroundColor(.red)
                Text(message).foregroundColor(.orange).font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 18) {
                    Text("Підключення PlayStation")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Sony не дозволяє вхід сторонніх програм за email і паролем. Потрібен токен NPSSO: 1) увійдіть на playstation.com у браузері; 2) відкрийте другу сторінку нижче; 3) скопіюйте 64 символи після \"npsso\" і вставте сюди.")
                        .foregroundColor(.gray)
                        .font(.footnote)
                        .padding(.horizontal)
                    
                    HStack(spacing: 20) {
                        Link("1. playstation.com", destination: URL(string: "https://www.playstation.com/")!)
                        Link("2. Отримати NPSSO", destination: URL(string: "https://ca.account.sony.com/api/v1/ssocookie")!)
                    }
                    .font(.footnote)
                    
                    SecureField("Вставте токен NPSSO", text: $npsso)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(model.stages) { stage in
                            line(for: stage)
                        }
                    }
                    .padding(.horizontal)
                    
                    Button(action: {
                        Task { await model.connect(npsso: npsso) }
                    }) {
                        Text(model.isConnected ? "ПІДКЛЮЧЕНО ДО PSN" : (model.isBusy ? "ПЕРЕВІРКА..." : "ПІДКЛЮЧИТИСЯ"))
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(model.isConnected ? Color.green : Color.blue)
                            .cornerRadius(12)
                    }
                    .disabled(model.isBusy)
                    .padding(.horizontal)
                }
                .padding(.top, 30)
            }
        }
    }
}
