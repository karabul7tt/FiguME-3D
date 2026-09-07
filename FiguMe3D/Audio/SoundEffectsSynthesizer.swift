import SwiftUI
import AVFoundation

class SoundEffectsSynthesizer {
    static let shared = SoundEffectsSynthesizer()
    
    private var isMuted = false
    private var engine = AVAudioEngine()
    private var player = AVAudioPlayerNode()
    private var outputFormat: AVAudioFormat?
    
    private init() {
        setupEngine()
    }
    
    private func setupEngine() {
        engine.attach(player)
        let format = engine.mainMixerNode.outputFormat(forBus: 0)
        self.outputFormat = format
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }
    
    func playPop() {
        playTone(frequency: 800.0, duration: 0.08)
    }
    
    func playCoin() {
        playTone(frequency: 987.77, duration: 0.1)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            self.playTone(frequency: 1318.51, duration: 0.25)
        }
    }
    
    func playChime() {
        let freqs = [1046.5, 1318.5, 1567.98, 2093.0]
        for (i, f) in freqs.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.05) {
                self.playTone(frequency: f, duration: 0.25)
            }
        }
    }
    
    func playPurr() {
        playTone(frequency: 85.0, duration: 0.4)
    }
    
    func playMunch() {
        playTone(frequency: 600.0, duration: 0.08)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            self.playTone(frequency: 950.0, duration: 0.08)
        }
    }
    
    private func playTone(frequency: Double, duration: Double) {
        if isMuted { return }
        
        guard let format = outputFormat ?? (engine.isRunning ? engine.mainMixerNode.outputFormat(forBus: 0) : nil) else { return }
        
        let sampleRate = format.sampleRate
        let channelCount = format.channelCount
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        
        let omega = 2.0 * .pi * frequency / sampleRate
        for frame in 0..<Int(frameCount) {
            let env = Float(1.0 - (Double(frame) / Double(frameCount)))
            let value = Float(sin(omega * Double(frame))) * 0.25 * env
            
            for ch in 0..<Int(channelCount) {
                buffer.floatChannelData?[ch][frame] = value
            }
        }
        
        if !engine.isRunning {
            try? engine.start()
        }
        
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }
}
