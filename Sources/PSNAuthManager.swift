import Foundation

/// Стан одного етапу підключення до PSN.
public enum StageState {
    case pending
    case running
    case ok
    case failed(String)
}

/// Реальна авторизація PSN через NPSSO-токен (потік: NPSSO -> код доступу -> токени).
/// Кожен метод повертає nil при успіху або текст помилки українською.
public final class PSNAuthManager: NSObject, URLSessionTaskDelegate {
    
    private let base = "https://ca.account.sony.com/api/authz/v3/oauth"
    private let redirectURI = "com.scee.psxandroid.scecompcall://redirect"
    private let clientID = "09515159-7237-4370-9b40-3806e67c0891"
    private let basicAuth = "Basic MDk1MTUxNTktNzIzNy00MzcwLTliNDAtMzgwNmU2N2MwODkxOnVjUGprYTV0bnRCMktxc1A="
    
    private lazy var session: URLSession = {
        URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
    }()
    
    /// Access-токен у пам'яті (на диск не зберігається).
    public private(set) var accessToken: String?
    
    /// Забороняємо автоматичні редіректи: код доступу приходить у заголовку Location.
    public func urlSession(_ session: URLSession,
                           task: URLSessionTask,
                           willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest,
                           completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
    
    /// Етап 1: перевірка формату NPSSO (64 символи, літери та цифри).
    public func validateNpssoFormat(_ npsso: String) -> String? {
        let value = npsso.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return "Токен NPSSO порожній" }
        if value.count != 64 { return "Токен NPSSO має містити 64 символи, а введено \(value.count)" }
        let allowed = CharacterSet.alphanumerics
        if value.unicodeScalars.contains(where: { !allowed.contains($0) }) {
            return "Токен NPSSO містить недопустимі символи (скопіюйте лише 64 символи без лапок)"
        }
        return nil
    }
    
    /// Етап 2: доступність серверів Sony.
    public func checkReachability() async -> String? {
        guard let url = URL(string: "https://ca.account.sony.com/") else { return "Невірна адреса сервера" }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        do {
            _ = try await session.data(for: request)
            return nil
        } catch {
            return "Немає доступу до серверів Sony: \(error.localizedDescription)"
        }
    }
    
    /// Етап 3: обмін NPSSO на код доступу.
    public func exchangeNpsso(_ npsso: String) async -> (code: String?, error: String?) {
        var components = URLComponents(string: "\(base)/authorize")
        components?.queryItems = [
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "psn:mobile.v2.core psn:clientapp")
        ]
        guard let url = components?.url else { return (nil, "Не вдалося сформувати запит до Sony") }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.httpShouldHandleCookies = false
        let token = npsso.trimmingCharacters(in: .whitespacesAndNewlines)
        request.setValue("npsso=\(token)", forHTTPHeaderField: "Cookie")
        
        do {
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return (nil, "Невідома відповідь сервера Sony") }
            
            if let location = http.value(forHTTPHeaderField: "Location"),
               let parts = URLComponents(string: location),
               let code = parts.queryItems?.first(where: { $0.name == "code" })?.value,
               !code.isEmpty {
                return (code, nil)
            }
            return (nil, "Sony не прийняла токен (HTTP \(http.statusCode)). NPSSO недійсний або прострочений - отримайте новий.")
        } catch {
            return (nil, "Помилка мережі: \(error.localizedDescription)")
        }
    }
    
    /// Етап 4: обмін коду доступу на токени.
    public func exchangeCode(_ code: String) async -> String? {
        guard let url = URL(string: "\(base)/token") else { return "Не вдалося сформувати запит до Sony" }
        
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "token_format", value: "jwt")
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(basicAuth, forHTTPHeaderField: "Authorization")
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)
        
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return "Невідома відповідь сервера Sony" }
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            if http.statusCode == 200, let token = json?["access_token"] as? String, !token.isEmpty {
                accessToken = token
                return nil
            }
            let details = (json?["error_description"] as? String) ?? (json?["error"] as? String) ?? ""
            return "Sony не видала токени (HTTP \(http.statusCode)) \(details)"
        } catch {
            return "Помилка мережі: \(error.localizedDescription)"
        }
    }
}
