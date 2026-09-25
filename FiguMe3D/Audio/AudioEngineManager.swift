import SwiftUI
import AVFoundation
import Speech

class AudioEngineManager: NSObject, ObservableObject, AVAudioRecorderDelegate, AVSpeechSynthesizerDelegate {
    static let shared = AudioEngineManager()
    
    @Published var audioLevel: Float = 0.0
    @Published var isListening: Bool = false
    @Published var isUserSpeaking: Bool = false
    @Published var isPlayingBack: Bool = false
    @Published var recognizedText: String = ""
    @Published var statusMessage: String = "Seni Dinliyorum 👂"
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "tr-TR"))
    
    // Ses Kayıt & Akıllı VAD (Voice Activity Detection)
    private var activeRecorder: AVAudioRecorder?
    private var meterTimer: Timer?
    private var speechStartTime: Date?
    private var silenceCounter: Int = 0
    private var idleDuration: TimeInterval = 0.0
    private var ambientNoiseFloor: Float = -48.0 // Dinamik ortam gürültü tabanı (dB)
    
    // Ses Oynatma & Efekt Motoru
    private var audioEngine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    private var timePitch = AVAudioUnitTimePitch()
    private var speechSynthesizer = AVSpeechSynthesizer()
    
    private var rawVoiceFileURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("figume_raw_voice.wav")
    }
    
    private var boostedFileURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("figume_boosted_voice.wav")
    }
    
    override private init() {
        super.init()
        speechSynthesizer.delegate = self
        setupAudioSession()
        setupAudioEngine()
        startContinuousListening()
    }
    
    // =========================================================================
    // 1. YÜKSEK SESLİ & KRİSTAL NETLİĞİNDE HOPARLÖR SES OTURUMU
    // =========================================================================
    func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            try session.overrideOutputAudioPort(.speaker)
        } catch {
            print("Audio Session error: \(error)")
        }
    }
    
    private func setupAudioEngine() {
        // Altın Oran Sevimli Figür Sesi: +540 cent tizleştirme, 1.10x hız
        timePitch.pitch = 540.0
        timePitch.rate = 1.10
        
        audioEngine.attach(playerNode)
        audioEngine.attach(timePitch)
        
        playerNode.volume = 1.0
        audioEngine.mainMixerNode.outputVolume = 1.0
        
        let format = audioEngine.mainMixerNode.outputFormat(forBus: 0)
        audioEngine.connect(playerNode, to: timePitch, format: format)
        audioEngine.connect(timePitch, to: audioEngine.mainMixerNode, format: format)
        
        try? audioEngine.start()
    }
    
    // =========================================================================
    // 2. KESİNTİSİZ AKILLI SES ALGILAMA (SIFIR İLK HECE KAYBI - PRE-ROLL BUFFER)
    // =========================================================================
    func startContinuousListening() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            guard let self = self, granted else { return }
            
            DispatchQueue.main.async {
                self.setupAudioSession()
                self.startIdleMonitoring()
            }
        }
    }
    
    private func startIdleMonitoring() {
        guard !isPlayingBack else { return }
        
        meterTimer?.invalidate()
        meterTimer = nil
        
        activeRecorder?.stop()
        activeRecorder = nil
        
        isUserSpeaking = false
        isListening = true
        statusMessage = "Seni Dinliyorum 👂"
        idleDuration = 0.0
        silenceCounter = 0
        speechStartTime = nil
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1, // Mono (Daha temiz konuşma algılama ve hafif dosya)
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsFloatKey: false
        ]
        
        do {
            activeRecorder = try AVAudioRecorder(url: rawVoiceFileURL, settings: settings)
            activeRecorder?.delegate = self
            activeRecorder?.isMeteringEnabled = true
            activeRecorder?.prepareToRecord()
            activeRecorder?.record()
        } catch {
            print("Active recorder start error: \(error)")
            return
        }
        
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.035, repeats: true) { [weak self] _ in
            self?.checkAudioVADProgress()
        }
    }
    
    private func checkAudioVADProgress() {
        guard let recorder = activeRecorder, recorder.isRecording, !isPlayingBack else { return }
        
        recorder.updateMeters()
        let power = recorder.averagePower(forChannel: 0)
        
        // UI Dalga Boyu Normalizasyonu
        let normalized = max(0.0, min(1.0, (power + 50.0) / 45.0))
        self.audioLevel = normalized
        
        if !isUserSpeaking {
            // Ortam gürültü seviyesini dinamik olarak kalibre et
            if power < -25.0 {
                ambientNoiseFloor = ambientNoiseFloor * 0.90 + power * 0.10
            }
            
            // Dinamik eşik: Arka plan sesinden 11 dB yüksek olmalı (min -44 dB, max -26 dB)
            let speechThreshold = max(-44.0, min(-26.0, ambientNoiseFloor + 11.0))
            
            if power > speechThreshold {
                // Kullanıcı konuşmaya başladı!
                // ÖNEMLİ: Recorder'ı ASLA DURDURMUYORUZ. Ses zaten dosyanın içinde akıyor!
                // İlk hece kaybı (First-Syllable Cutoff) tamamen bu sayede engellenir.
                isUserSpeaking = true
                statusMessage = "Dinliyorum... 🎙️"
                speechStartTime = Date()
                silenceCounter = 0
            } else {
                idleDuration += 0.035
                // Kullanıcı uzun süre konuşmadıysa WAV dosyasının büyümesini önlemek için 6 saniyede bir sıfırla
                if idleDuration >= 6.0 {
                    idleDuration = 0.0
                    recorder.stop()
                    recorder.prepareToRecord()
                    recorder.record()
                }
            }
        } else {
            // Kullanıcı aktif olarak konuşuyor
            let speechThreshold = max(-44.0, min(-26.0, ambientNoiseFloor + 11.0))
            let elapsed = Date().timeIntervalSince(speechStartTime ?? Date())
            
            if power > (speechThreshold - 3.5) {
                silenceCounter = 0
            } else {
                silenceCounter += 1
            }
            
            // Konuşma sonlanma koşulu:
            // ~700ms (20 x 35ms) sessizlik ve en az 0.35 saniye konuşma VEYA maksimum 7.5 saniye
            if (silenceCounter >= 20 && elapsed >= 0.35) || elapsed >= 7.5 {
                finishSpeechAndRepeat()
            }
        }
    }
    
    private func finishSpeechAndRepeat() {
        meterTimer?.invalidate()
        meterTimer = nil
        isUserSpeaking = false
        
        activeRecorder?.stop()
        activeRecorder = nil
        
        processAndPlaySmartTrimmedAudio()
    }
    
    // =========================================================================
    // 3. AKILLI SES BUDAMA (TRIMMING) & DİJİTAL KAZANÇ NORMALİZASYONU
    // =========================================================================
    private func processAndPlaySmartTrimmedAudio() {
        guard FileManager.default.fileExists(atPath: rawVoiceFileURL.path) else {
            startIdleMonitoring()
            return
        }
        
        do {
            let session = AVAudioSession.sharedInstance()
            try? session.overrideOutputAudioPort(.speaker)
            
            let audioFile = try AVAudioFile(forReading: rawVoiceFileURL)
            let frameCount = AVAudioFrameCount(audioFile.length)
            
            // Çok kısa veya anlamsız kayıtları yoksay (en az 0.25 saniye)
            guard frameCount > 11000 else {
                startIdleMonitoring()
                return
            }
            
            guard let rawBuffer = AVAudioPCMBuffer(pcmFormat: audioFile.processingFormat, frameCapacity: frameCount) else {
                startIdleMonitoring()
                return
            }
            try audioFile.read(into: rawBuffer)
            
            guard let channelData = rawBuffer.floatChannelData else {
                startIdleMonitoring()
                return
            }
            
            let samples = Int(rawBuffer.frameLength)
            let ptr = channelData[0]
            
            // 1. Zirve (Peak) Seviyesini Bul
            var maxPeak: Float = 0.0001
            for i in 0..<samples {
                let absVal = abs(ptr[i])
                if absVal > maxPeak { maxPeak = absVal }
            }
            
            // Eğer neredeyse sessizse (yanlışlıkla tıkırtı) iptal et
            guard maxPeak > 0.025 else {
                startIdleMonitoring()
                return
            }
            
            // 2. Başlangıç ve Bitiş Ses Sınırlarını Keşfet (Audible Bounds)
            let speechCutoffThreshold = max(0.015, maxPeak * 0.08)
            var firstAudibleSample = 0
            for i in 0..<samples {
                if abs(ptr[i]) >= speechCutoffThreshold {
                    firstAudibleSample = i
                    break
                }
            }
            
            var lastAudibleSample = samples - 1
            for i in stride(from: samples - 1, through: 0, by: -1) {
                if abs(ptr[i]) >= speechCutoffThreshold {
                    lastAudibleSample = i
                    break
                }
            }
            
            // Pre-roll (ilk heceyi, nefes ve ünsüz sesleri kaçırmamak için 90ms geriye git)
            let sampleRate = audioFile.processingFormat.sampleRate
            let preRollFrames = Int(sampleRate * 0.09)
            // Post-roll (kelimenin son hecesinin doğal sönümlenmesi için 130ms ileriye git)
            let postRollFrames = Int(sampleRate * 0.13)
            
            let startFrame = max(0, firstAudibleSample - preRollFrames)
            let endFrame = min(samples, lastAudibleSample + postRollFrames)
            let trimmedLength = endFrame - startFrame
            
            guard trimmedLength > 8000 else {
                startIdleMonitoring()
                return
            }
            
            // 3. Budanmış & Kazanç Uygulanmış Yeni Buffer Oluştur
            guard let trimmedBuffer = AVAudioPCMBuffer(pcmFormat: audioFile.processingFormat, frameCapacity: AVAudioFrameCount(trimmedLength)) else {
                startIdleMonitoring()
                return
            }
            trimmedBuffer.frameLength = AVAudioFrameCount(trimmedLength)
            
            // Dijital Kazanç (Target Peak %96) - En az 1.5x, en fazla 5.0x
            let targetPeak: Float = 0.96
            let gain = min(5.0, max(1.5, targetPeak / maxPeak))
            
            if let destPtr = trimmedBuffer.floatChannelData?[0] {
                for i in 0..<trimmedLength {
                    var sampleVal = ptr[startFrame + i] * gain
                    if sampleVal > 1.0 { sampleVal = 1.0 }
                    else if sampleVal < -1.0 { sampleVal = -1.0 }
                    destPtr[i] = sampleVal
                }
            }
            
            // 4. Hazır Dosyaya Yaz ve Oynat
            if FileManager.default.fileExists(atPath: boostedFileURL.path) {
                try? FileManager.default.removeItem(at: boostedFileURL)
            }
            let boostedFile = try AVAudioFile(forWriting: boostedFileURL, settings: audioFile.fileFormat.settings)
            try boostedFile.write(from: trimmedBuffer)
            
            // Türkçe kelime analizi yap
            analyzeRecordedSpeech(url: boostedFileURL)
            
            // Oynatma Motorunu Başlat
            playerNode.volume = 1.0
            audioEngine.mainMixerNode.outputVolume = 1.0
            
            if !audioEngine.isRunning {
                try audioEngine.start()
            }
            
            isPlayingBack = true
            statusMessage = "Tekrarlıyor! 🗣️🎵"
            
            let playFile = try AVAudioFile(forReading: boostedFileURL)
            playerNode.scheduleFile(playFile, at: nil) { [weak self] in
                DispatchQueue.main.async {
                    self?.isPlayingBack = false
                    SoundEffectsSynthesizer.shared.playGiggle()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        self?.startIdleMonitoring()
                    }
                }
            }
            
            playerNode.play()
            
        } catch {
            print("Audio processing/playback error: \(error)")
            startIdleMonitoring()
        }
    }
    
    // Manuel Bas-Konuş Tetikleyicisi
    func triggerManualRepeat() {
        if isPlayingBack { return }
        if isUserSpeaking {
            finishSpeechAndRepeat()
        } else {
            isUserSpeaking = true
            statusMessage = "Dinliyorum... 🎙️"
            speechStartTime = Date()
            silenceCounter = 0
        }
    }
    
    // Metin Seslendirme
    func speakPhrase(_ text: String, completion: (() -> Void)? = nil) {
        speechSynthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.pitchMultiplier = 1.55
        utterance.rate = 0.52
        utterance.voice = AVSpeechSynthesisVoice(language: "tr-TR")
        
        isPlayingBack = true
        speechSynthesizer.speak(utterance)
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isPlayingBack = false
            self.startIdleMonitoring()
        }
    }
    
    // =========================================================================
    // 4. TÜRKÇE SES VE KELİME TANIMA (SFSpeechRecognizer)
    // =========================================================================
    private func analyzeRecordedSpeech(url: URL) {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else { return }
        
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        
        recognizer.recognitionTask(with: request) { [weak self] result, _ in
            guard let self = self, let result = result else { return }
            let transcription = result.bestTranscription.formattedString.lowercased()
            DispatchQueue.main.async {
                self.recognizedText = transcription
                self.processSpeechCommands(transcription)
            }
        }
    }
    
    private func processSpeechCommands(_ text: String) {
        print("🗣️ Algılanan Konuşma: \(text)")
        
        // Anahtar kelime filtreleri
        if text.contains("aç") || text.contains("yemek") || text.contains("mama") || text.contains("besle") || text.contains("acık") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "food")
        } else if text.contains("uyu") || text.contains("yatak") || text.contains("gece") || text.contains("uyku") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "sleep")
        } else if text.contains("banyo") || text.contains("yıkan") || text.contains("köpük") || text.contains("duş") || text.contains("su") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "bath")
        } else if text.contains("dans") || text.contains("zıpla") || text.contains("oyun") || text.contains("oyna") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "dance")
        } else if text.contains("tatlı") || text.contains("güzel") || text.contains("seviyorum") || text.contains("aşkım") || text.contains("canım") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "love")
        } else if text.contains("miyav") || text.contains("kedi") || text.contains("pisi") || text.contains("hav") || text.contains("köpek") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "meow")
        }
    }
}
