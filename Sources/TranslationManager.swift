import Foundation

/// Менеджер перекладу на базі Gemini API з реабілітацією та валідацією ключа (BYOK).
public class TranslationManager {
    
    private var apiKey: String?
    private let modelName = "gemini-2.0-flash"
    
    public init() {
        self.apiKey = UserDefaults.standard.string(forKey: "UserGeminiAPIKey")
    }
    
    public func setApiKey(_ key: String) {
        self.apiKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(self.apiKey, forKey: "UserGeminiAPIKey")
    }
    
    public func hasApiKey() -> Bool {
        guard let key = apiKey, !key.isEmpty else { return false }
        return true
    }
    
    /// Реальна перевірка валідності Gemini API ключа через тестовий запит
    public func validateApiKey(completion: @escaping (Bool, String) -> Void) {
        guard let key = apiKey, !key.isEmpty else {
            completion(false, "Ключ порожній")
            return
        }
        
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(key)"
        guard let url = URL(string: endpoint) else {
            completion(false, "Невірний формат URL")
            return
        }
        
        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": "Ping"]]]
            ]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(false, "Помилка серіалізації запиту")
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(false, "Помилка мережі: \(error.localizedDescription)")
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(false, "Невідома відповідь сервера")
                return
            }
            
            if httpResponse.statusCode == 200 {
                completion(true, "Ключ успішно перевірено і працює!")
            } else if httpResponse.statusCode == 400 || httpResponse.statusCode == 403 {
                completion(false, "Помилка: невірний API-ключ Google Gemini")
            } else {
                completion(false, "Помилка сервера Google: код \(httpResponse.statusCode)")
            }
        }.resume()
    }
    
    /// Переклад тексту субтитрів українською мовою
    public func translate(text: String, completion: @escaping (String?) -> Void) {
        guard let key = apiKey, !key.isEmpty else {
            completion(nil)
            return
        }
        
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(key)"
        let prompt = "Переклади цей ігровий субтитр українською мовою лаконічно і природно, адаптуючи під контекст діалогу. Поверни лише переклад без зайвих коментарів: \"\(text)\""
        
        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ]
        ]
        
        guard let url = URL(string: endpoint) else {
            completion(nil)
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(nil)
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data, error == nil else {
                completion(nil)
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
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
            } catch {
                completion(nil)
            }
        }.resume()
    }
}
