import Foundation
import AVFoundation

/// Менеджер налаштувань додатку (голоси, швидкість озвучки, збереження пресетів).
public class SettingsManager {
    
    public static let shared = SettingsManager()
    
    private let speechRateKey = "UserSpeechRate"
    private let selectedVoiceKey = "UserSelectedVoiceId"
    
    private init() {}
    
    /// Швидкість мовлення (за замовчуванням 1.1)
    public var speechRate: Float {
        get {
            let val = UserDefaults.standard.float(forKey: speechRateKey)
            return val == 0 ? 1.1 : val
        }
        set {
            UserDefaults.standard.set(newValue, forKey: speechRateKey)
        }
    }
    
    /// Ідентифікатор обраного українського голосу
    public var selectedVoiceIdentifier: String? {
        get {
            return UserDefaults.standard.string(forKey: selectedVoiceKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: selectedVoiceKey)
        }
    }
    
    /// Список доступних українських голосів у системі iOS
    public func availableUkrainianVoices() -> [AVSpeechSynthesisVoice] {
        return AVSpeechSynthesisVoice.speechVoices().filter { $0.language.starts(with: "uk") }
    }
}
