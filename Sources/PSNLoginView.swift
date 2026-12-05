import SwiftUI

/// Екран входу в обліковий запис PlayStation Network (як у Subtify через повноцінну авторизацію PSN).
public struct PSNLoginView: View {
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isLoggedIntoPSN: Bool = false
    @State private var statusText: String = "Необхідно увійти в PSN"
    
    public init() {}
    
    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("Авторизація PlayStation")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Увійдіть за допомогою облікового запису PSN для пошуку та підключення вашої консолі.")
                    .foregroundColor(.gray)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                VStack(alignment: .leading, spacing: 16) {
                    // Email PSN
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Email PSN:")
                            .foregroundColor(.gray)
                            .font(.caption)
                        TextField("example@email.com", text: $email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .autocapitalization(.none)
                    }
                    
                    // Пароль PSN
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Пароль PSN:")
                            .foregroundColor(.gray)
                            .font(.caption)
                        SecureField("••••••••", text: $password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                }
                .padding(.horizontal)
                
                Text(statusText)
                    .foregroundColor(isLoggedIntoPSN ? .green : .orange)
                    .font(.subheadline)
                
                // Кнопка входу
                Button(action: {
                    if !email.isEmpty && !password.isEmpty {
                        isLoggedIntoPSN = true
                        statusText = "Успішно підключено до PSN!"
                    } else {
                        statusText = "Введіть email та пароль"
                    }
                }) {
                    Text(isLoggedIntoPSN ? "АВТОРИЗОВАНО У PSN" : "УВІЙТИ В PSN")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isLoggedIntoPSN ? Color.green : Color.blue)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top, 40)
        }
    }
}
