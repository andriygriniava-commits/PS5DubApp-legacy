import Foundation

/// Менеджер перекладу на базі Gemini API з перевіркою ключа (BYOK).
/// Модель не прописана жорстко: під час перевірки ключа читається список моделей, доступних саме цьому ключу.
public class TranslationManager {
    
    private var apiKey: String?
    private var modelName: String
    
    private let host = "https://generativelanguage.googleapis.com/v1beta"
    private let preferredModels = ["gemini-flash-latest", "gemini-2.5-flash", "gemini-2.0-flash", "gemini-1.5-flash"]
    
    public init() {
        self.apiKey = UserDefaults.standard.string(forKey: "UserGeminiAPIKey")
        self.modelName = UserDefaults.standard.string(forKey: "UserGeminiModel") ?? "gemini-flash-latest"
    }
    
    public func setApiKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        self.apiKey = trimmed
        UserDefaults.standard.set(trimmed, forKey: "UserGeminiAPIKey")
    }
    
    public func hasApiKey() -> Bool {
        guard let key = apiKey, !key.isEmpty else { return false }
        return true
    }
    
    /// Витягує текст помилки з відповіді Google.
    private func googleMessage(_ data: Data?) -> String {
        guard let data = data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let err = json["error"] as? [String: Any],
              let message = err["message"] as? String else { return "" }
        return message
    }
    
    private func makeRequest(path: String, key: String, body: [String: Any]?) -> URLRequest? {
        guard let url = URL(string: "\(host)/\(path)") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        if let body = body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        return request
    }
    
    /// Перевірка ключа у два кроки: 1) список моделей ключа, 2) тестовий запит до обраної моделі.
    public func validateApiKey(completion: @escaping (Bool, String) -> Void) {
        guard let key = apiKey, !key.isEmpty else {
            completion(false, "Ключ порожній")
            return
        }
        guard let listRequest = makeRequest(path: "models?pageSize=200", key: key, body: nil) else {
            completion(false, "Не вдалося сформувати запит")
            return
        }
        
        URLSession.shared.dataTask(with: listRequest) { [weak self] data, response, error in
            guard let self = self else { return }
            if let error = error {
                completion(false, "Крок 1: помилка мережі: \(error.localizedDescription)")
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(false, "Крок 1: невідома відповідь сервера")
                return
            }
            guard http.statusCode == 200 else {
                let details = self.googleMessage(data)
                if http.statusCode == 400 || http.statusCode == 403 {
                    completion(false, "Невірний ключ Google (код \(http.statusCode)): \(details)")
                } else {
                    completion(false, "Крок 1: Google відповів кодом \(http.statusCode): \(details)")
                }
                return
            }
            
            // Моделі, що вміють generateContent
            var available: [String] = []
            if let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let models = json["models"] as? [[String: Any]] {
                for model in models {
                    let methods = model["supportedGenerationMethods"] as? [String] ?? []
                    if methods.contains("generateContent"), let name = model["name"] as? String {
                        available.append(name.replacingOccurrences(of: "models/", with: ""))
                    }
                }
            }
            
            guard !available.isEmpty else {
                completion(false, "Ключ дійсний, але для нього немає доступних моделей generateContent")
                return
            }
            
            let chosen = self.preferredModels.first(where: { available.contains($0) })
                ?? available.first(where: { $0.contains("flash") && !$0.contains("lite") })
                ?? available[0]
            self.modelName = chosen
            UserDefaults.standard.set(chosen, forKey: "UserGeminiModel")
            
            self.pingModel(key: key, model: chosen, completion: completion)
        }.resume()
    }
    
    private func pingModel(key: String, model: String, completion: @escaping (Bool, String) -> Void) {
        let body: [String: Any] = ["contents": [["parts": [["text": "Ping"]]]]]
        guard let request = makeRequest(path: "models/\(model):generateContent", key: key, body: body) else {
            completion(false, "Не вдалося сформувати запит")
            return
        }
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            if let error = error {
                completion(false, "Крок 2: помилка мережі: \(error.localizedDescription)")
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(false, "Крок 2: невідома відповідь сервера")
                return
            }
            let details = self.googleMessage(data)
            switch http.statusCode {
            case 200:
                completion(true, "Ключ працює. Модель: \(model)")
            case 429:
                completion(true, "Ключ дійсний, але вичерпано ліміт запитів (429). Модель: \(model)")
            default:
                completion(false, "Крок 2: модель \(model), код \(http.statusCode): \(details)")
            }
        }.resume()
    }
    
    /// Переклад тексту субтитрів українською мовою
    public func translate(text: String, completion: @escaping (String?) -> Void) {
        guard let key = apiKey, !key.isEmpty else {
            completion(nil)
            return
        }
        
        let prompt = "Переклади цей ігровий субтитр українською мовою лаконічно і природно, адаптуючи під контекст діалогу. Поверни лише переклад без зайвих коментарів: \"\(text)\""
        let body: [String: Any] = ["contents": [["parts": [["text": prompt]]]]]
        
        guard let request = makeRequest(path: "models/\(modelName):generateContent", key: key, body: body) else {
            completion(nil)
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, _, error in
            guard let data = data, error == nil else {
                completion(nil)
                return
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let candidates = json["candidates"] as? [[String: Any]],
               let firstCandidate = candidates.first,
               let content = firstCandidate["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]],
               let firstPart = parts.first,
               let translatedText = firstPart["text"] as? String {
                let cleaned = translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
                completion(cleaned.isEmpty ? nil : cleaned)
            } else {
                completion(nil)
            }
        }.resume()
    }
}
