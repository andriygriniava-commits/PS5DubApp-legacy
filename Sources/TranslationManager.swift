import Foundation

/// Менеджер перекладу на базі Gemini API з перевіркою ключа (BYOK).
/// Модель не прописана жорстко: під час перевірки ключа читається список моделей, доступних саме цьому ключу.
public class TranslationManager {
    
    private var apiKey: String?
    private var modelName: String
    
    private let host = "https://generativelanguage.googleapis.com/v1beta"
    private let preferredModels = ["gemini-3.8-flash", "gemini-3.7-flash", "gemini-3.6-flash", "gemini-3.5-flash", "gemini-3-flash-preview", "gemini-3.1-flash-lite"]
    
    public init() {
        self.apiKey = UserDefaults.standard.string(forKey: "UserGeminiAPIKey")
        self.modelName = UserDefaults.standard.string(forKey: "UserGeminiModel") ?? "gemini-3.6-flash"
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
    
    /// Перевірка ключа: 1) список моделей ключа, 2) тестовий запит по черзі до кожної кандидатки,
    /// поки одна не відповість. Список Google показує й недоступні моделі, тому йому не віримо.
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
            
            // Кандидати: спочатку наші улюблені (від найкращої), далі решта flash без lite/tts/image.
            var candidates = self.preferredModels.filter { available.contains($0) }
            let extra = available.filter {
                $0.contains("flash") && !$0.contains("lite") && !$0.contains("tts")
                    && !$0.contains("image") && !$0.contains("omni") && !candidates.contains($0)
            }
            candidates.append(contentsOf: extra)
            if candidates.isEmpty { candidates = available }
            
            self.tryModels(candidates, key: key, index: 0, failures: [], completion: completion)
        }.resume()
    }
    
    /// Пробує моделі по черзі. 200 -> обрано; 404/429/інше -> наступна. Підсумок показує, що з якою сталося.
    private func tryModels(_ models: [String], key: String, index: Int, failures: [String],
                           completion: @escaping (Bool, String) -> Void) {
        guard index < models.count else {
            let report = failures.prefix(4).joined(separator: "; ")
            completion(false, "Ключ дійсний, але жодна модель не відповіла: \(report)")
            return
        }
        let model = models[index]
        let body: [String: Any] = ["contents": [["parts": [["text": "Ping"]]]]]
        guard let request = makeRequest(path: "models/\(model):generateContent", key: key, body: body) else {
            completion(false, "Не вдалося сформувати запит")
            return
        }
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            var failed = failures
            if let error = error {
                failed.append("\(model): мережа (\(error.localizedDescription))")
            } else if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 {
                    self.modelName = model
                    UserDefaults.standard.set(model, forKey: "UserGeminiModel")
                    let note = failures.isEmpty ? "" : " (пропущено: \(failures.count))"
                    completion(true, "Ключ працює. Модель: \(model)\(note)")
                    return
                }
                let reason = http.statusCode == 429 ? "ліміт вичерпано" : (http.statusCode == 404 ? "недоступна" : "код \(http.statusCode)")
                failed.append("\(model): \(reason)")
            } else {
                failed.append("\(model): невідома відповідь")
            }
            self.tryModels(models, key: key, index: index + 1, failures: failed, completion: completion)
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
