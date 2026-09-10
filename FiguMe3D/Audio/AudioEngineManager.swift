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
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "tr-TR"))
    private var audioRecorder: AVAudioRecorder?
    private var audioEngine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    private var timePitch = AVAudioUnitTimePitch()
    private var speechSynthesizer = AVSpeechSynthesizer()
    
    private var meterTimer: Timer?
    private var silenceCounter: Int = 0
    private var speechFrames: Int = 0
    private var isRecordingSpeech = false
    
    private var audioFileURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("figume_voice.wav")
    }
    
    override private init() {
        super.init()
        speechSynthesizer.delegate = self
        setupAudioSession()
        setupAudioEngine()
        startContinuousListening()
    }
    
    func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .videoChat, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            print("Audio Session error: \(error)")
        }
    }
    
    private func setupAudioEngine() {
        // Ultra Tatlı Kawaii FiguMe 3D Ses Tonu (+850 cent tizleştirme + 1.35x hız)
        timePitch.pitch = 850.0
        timePitch.rate = 1.35
        
        audioEngine.attach(playerNode)
        audioEngine.attach(timePitch)
        
        let format = audioEngine.mainMixerNode.outputFormat(forBus: 0)
        audioEngine.connect(playerNode, to: timePitch, format: format)
        audioEngine.connect(timePitch, to: audioEngine.mainMixerNode, format: format)
        
        try? audioEngine.start()
    }
    
    func startContinuousListening() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            guard let self = self, granted else { return }
            
            DispatchQueue.main.async {
                self.setupRecorder()
                self.startMonitoring()
            }
        }
    }
    
    private func setupRecorder() {
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 2,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsFloatKey: false
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: audioFileURL, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.prepareToRecord()
        } catch {
            print("Recorder setup error: \(error)")
        }
    }
    
    private func startMonitoring() {
        guard let recorder = audioRecorder else { return }
        if !recorder.isRecording {
            recorder.record()
        }
        
        isListening = true
        meterTimer?.invalidate()
        
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.checkAudioLevel()
        }
    }
    
    private func checkAudioLevel() {
        guard let recorder = audioRecorder, recorder.isRecording, !isPlayingBack else { return }
        
        recorder.updateMeters()
        let power = recorder.averagePower(forChannel: 0)
        
        let threshold: Float = -42.0
        let normalizedLevel = max(0.0, min(1.0, (power + 50.0) / 50.0))
        self.audioLevel = normalizedLevel
        
        if power > threshold {
            speechFrames += 1
            silenceCounter = 0
            if speechFrames >= 2 {
                isUserSpeaking = true
                isRecordingSpeech = true
            }
        } else if isRecordingSpeech {
            silenceCounter += 1
            if silenceCounter >= 14 { // 700ms sessizlik
                finishAndRepeatSpeech()
            }
        }
    }
    
    private func finishAndRepeatSpeech() {
        meterTimer?.invalidate()
        meterTimer = nil
        isUserSpeaking = false
        isRecordingSpeech = false
        speechFrames = 0
        silenceCounter = 0
        
        audioRecorder?.stop()
        analyzeRecordedSpeech(url: audioFileURL)
        playPitchShiftedVoice()
    }
    
    private func playPitchShiftedVoice() {
        guard FileManager.default.fileExists(atPath: audioFileURL.path) else {
            resumeListening()
            return
        }
        
        do {
            let audioFile = try AVAudioFile(forReading: audioFileURL)
            let length = AVAudioFrameCount(audioFile.length)
            
            guard length > 8820 else {
                resumeListening()
                return
            }
            
            let fileFormat = audioFile.processingFormat
            audioEngine.disconnectNodeOutput(playerNode)
            audioEngine.disconnectNodeOutput(timePitch)
            
            audioEngine.connect(playerNode, to: timePitch, format: fileFormat)
            audioEngine.connect(timePitch, to: audioEngine.mainMixerNode, format: fileFormat)
            
            if !audioEngine.isRunning {
                try audioEngine.start()
            }
            
            isPlayingBack = true
            
            playerNode.scheduleFile(audioFile, at: nil) { [weak self] in
                DispatchQueue.main.async {
                    self?.isPlayingBack = false
                    // Ses bittiğinde tatlı kedi mırıltısı & kıkırdaması çal
                    SoundEffectsSynthesizer.shared.playPurr()
                    self?.resumeListening()
                }
            }
            
            playerNode.play()
        } catch {
            print("Playback error: \(error)")
            resumeListening()
        }
    }
    
    private func resumeListening() {
        setupRecorder()
        startMonitoring()
    }
    
    func speakPhrase(_ text: String, completion: (() -> Void)? = nil) {
        speechSynthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.pitchMultiplier = 1.85 // Çok şirin anime/FiguMe 3D tonu
        utterance.rate = 0.54
        utterance.voice = AVSpeechSynthesisVoice(language: "tr-TR")
        
        isPlayingBack = true
        speechSynthesizer.speak(utterance)
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isPlayingBack = false
            self.resumeListening()
        }
    }
    
    // =========================================================================
    // TÜRKÇE SES VE KELİME TANIMA (SFSpeechRecognizer)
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
        } else if text.contains("miyav") || text.contains("kedi") || text.contains("pisi") {
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeSpeechCommand"), object: "meow")
        }
    }
}
