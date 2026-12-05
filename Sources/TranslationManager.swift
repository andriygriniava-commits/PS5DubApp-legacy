import Foundation

/// Менеджер перекладу на базі Gemini API за моделлю BYOK (Bring Your Own Key).
/// Забезпечує переклад розпізнаного тексту субтитрів у реальному часі.
public class TranslationManager {
    
    private var apiKey: String?
    private let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent"
    
    public init() {
        // Завантаження ключа з Keychain (спрощено для прикладу)
        self.apiKey = UserDefaults.standard.string(forKey: "UserGeminiAPIKey")
    }
    
    public func setApiKey(_ key: String) {
        self.apiKey = key
        UserDefaults.standard.set(key, forKey: "UserGeminiAPIKey")
    }
    
    public func hasApiKey() -> Bool {
        guard let key = apiKey, !key.isEmpty else { return false }
        return true
    }
    
    /// Переклад тексту субтитрів українською мовою
    public func translate(text: String, completion: @escaping (String?) -> Void) {
        guard let key = apiKey, !key.isEmpty else {
            completion(nil)
            return
        }
        
        let prompt = "Переклади цей ігровий субтитр українською мовою лаконічно і природно, адаптуючи під контекст діалогу. Поверни лише переклад без зайвих коментарів: \"\(text)\""
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ]
        ]
        
        guard let url = URL(string: "\(endpoint)?key=\(key)") else {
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
