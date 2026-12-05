import Foundation
import AVFoundation

/// Модуль синтезу мови (Text-to-Speech / TTS) та маршрутизації аудіо.
/// Озвучує перекладений текст у реальному часі та виводить у навушники гравця.
public class AudioSynthesizer: NSObject, AVSpeechSynthesizerDelegate {
    
    private let synthesizer = AVSpeechSynthesizer()
    private let audioSession = AVAudioSession.sharedInstance()
    
    public override init() {
        super.init()
        synthesizer.delegate = self
        configureAudioSession()
    }
    
    /// Налаштування аудіосесії для одночасного відтворення зі стрімом без повної зупинки звуку гри
    private func configureAudioSession() {
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.mixWithOthers, .allowBluetooth])
            try audioSession.setActive(true)
        } catch {
            print("Помилка налаштування аудіосесії: \(error.localizedDescription)")
        }
    }
    
    /// Озвучування перекладеного тексту українською мовою
    public func speak(text: String, voiceIdentifier: String? = nil) {
        // Зупиняємо попередню репліку, щоб не було накладання швидких діалогів
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.1 // трохи швидше для динамічних ігор
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        // Вибираємо український голос (предпочитаємо Neural / Enhanced, якщо доступно)
        if let customVoice = AVSpeechSynthesisVoice(identifier: voiceIdentifier ?? "") {
            utterance.voice = customVoice
        } else if let ukVoice = AVSpeechSynthesisVoice(language: "uk-UA") {
            utterance.voice = ukVoice
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        }
        
        synthesizer.speak(utterance)
    }
    
    public func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
