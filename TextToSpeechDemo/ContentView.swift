import SwiftUI
import AVFoundation
import Translation

struct ContentView: View {
    @State private var name: String = ""
    @State private var languageCode: String = ""
    @State private var errorString = ""
    @State private var speekRate = 1 as Double
    @State private var isSpeaking = false
    @StateObject private var viewModel = SpeechDelegate()
    private let synthesizer = AVSpeechSynthesizer()
    @State private var translateConfig: TranslationSession.Configuration? = nil
    private var speechText: String {
        "Hello \(name)"
    }
    
    var body: some View {
        VStack {
            TextField("What's your name?", text: $name)
                .textFieldStyle(.roundedBorder)
            
            TextField("Language (e.g. en-US, vi-VN)", text: $languageCode)
                .textFieldStyle(.roundedBorder)
            
            Slider(value: $speekRate, in: 0...1)
                .padding(.vertical)
            
            Button {
                if viewModel.isSpeaking {
                    synthesizer.stopSpeaking(at: .immediate)
                } else {
                    if name.isEmpty {
                        errorString = "Name is required!"
                    } else {
                        speak(text: speechText)
                    }
                }
            } label: {
                if viewModel.isSpeaking {
                    Text("Stop speaking")
                } else {
                    Text("Speek this name")
                }
            }
            .buttonStyle(.bordered)
            
            if !viewModel.isSpeaking && !languageCode.isEmpty {
                Button {
                    translateAndSpeak()
                } label: {
                    Text("Translate")
                }
                .buttonStyle(.bordered)
            }
        }
        .animation(.bouncy, value: viewModel.isSpeaking)
        .padding()
        .alert(
            "Error",
            isPresented: .init(
                get: { !errorString.isEmpty },
                set: {
                    if !$0 {
                        errorString = ""
                    }
                }
            )
        ) {
            
        } message: {
            Text(errorString)
        }
        .onAppear {
            synthesizer.delegate = viewModel
        }
        .translationTask(translateConfig) { session in
            do {
                let response = try await session.translate(speechText)
                speak(text: response.sourceText)
            } catch {
                errorString = "Translation failed: \(error)"
            }
        }
    }
    
    @MainActor private func speak(text: String) {
        let utterance = AVSpeechUtterance(string: "Hello \(name)")
        utterance.rate = Float(speekRate)
        
        if !languageCode.isEmpty, let match = AVSpeechSynthesisVoice.speechVoices().first(where: { $0.language.lowercased().hasPrefix(languageCode.lowercased()) }) {
            utterance.voice = match
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
        }
        
        synthesizer.speak(utterance)
    }
    
    private func translateAndSpeak() {
        guard translateConfig == nil else {
            translateConfig?.invalidate()
            return
        }
        self.translateConfig = TranslationSession.Configuration(target: Locale.Language(identifier: languageCode))
    }
}

#Preview {
    ContentView()
}

final class SpeechDelegate: NSObject, AVSpeechSynthesizerDelegate, ObservableObject {
    @Published var isSpeaking: Bool = false
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        isSpeaking = true
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
