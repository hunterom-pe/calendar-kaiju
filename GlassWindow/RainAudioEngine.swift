import AVFoundation

final class RainAudioEngine {
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let thunderPlayerNode = AVAudioPlayerNode()
    private var audioBuffer: AVAudioPCMBuffer?
    
    private(set) var volume: Float = 0.5
    private var isPlaying: Bool = false
    private var fadeTimer: Timer?
    
    init() {
        setupAudioEngine()
    }
    
    private func setupAudioEngine() {
        let mainMixer = audioEngine.mainMixerNode
        audioEngine.attach(playerNode)
        audioEngine.attach(thunderPlayerNode)
        
        let format = mainMixer.outputFormat(forBus: 0)
        let sampleRate = Float(format.sampleRate > 0 ? format.sampleRate : 44100.0)
        let channelCount = format.channelCount > 0 ? format.channelCount : 2
        
        audioEngine.connect(playerNode, to: mainMixer, format: format)
        audioEngine.connect(thunderPlayerNode, to: mainMixer, format: format)
        
        // Generate continuous organic rain sound buffer (8 seconds seamless loop)
        let frameCount = AVAudioFrameCount(sampleRate * 8.0)
        guard let pcmBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        pcmBuffer.frameLength = frameCount
        
        generateRainNoise(buffer: pcmBuffer, sampleRate: sampleRate, channelCount: Int(channelCount))
        self.audioBuffer = pcmBuffer
        
        do {
            try audioEngine.start()
        } catch {
            print("Failed to start AVAudioEngine: \(error)")
        }
    }
    
    private func generateRainNoise(buffer: AVAudioPCMBuffer, sampleRate: Float, channelCount: Int) {
        guard let channels = buffer.floatChannelData else { return }
        let frameCount = Int(buffer.frameLength)
        
        var b0 = [Float](repeating: 0, count: channelCount)
        var b1 = [Float](repeating: 0, count: channelCount)
        var b2 = [Float](repeating: 0, count: channelCount)
        var b3 = [Float](repeating: 0, count: channelCount)
        var b4 = [Float](repeating: 0, count: channelCount)
        var b5 = [Float](repeating: 0, count: channelCount)
        var b6 = [Float](repeating: 0, count: channelCount)
        
        for frame in 0..<frameCount {
            for ch in 0..<channelCount {
                let white = Float.random(in: -1.0...1.0)
                
                // Filtered pink noise algorithm
                b0[ch] = 0.99886 * b0[ch] + white * 0.0555179
                b1[ch] = 0.99332 * b1[ch] + white * 0.0750759
                b2[ch] = 0.96900 * b2[ch] + white * 0.1538520
                b3[ch] = 0.86650 * b3[ch] + white * 0.3104856
                b4[ch] = 0.55000 * b4[ch] + white * 0.5329522
                b5[ch] = -0.7616 * b5[ch] - white * 0.0168980
                
                let pink = b0[ch] + b1[ch] + b2[ch] + b3[ch] + b4[ch] + b5[ch] + b6[ch] + white * 0.5362
                b6[ch] = white * 0.115926
                
                // Gentle swell for natural atmospheric variation
                let swell = 0.85 + 0.15 * sin(Float(frame) / (sampleRate * 2.5) * Float.pi * 2.0)
                
                // Occasional droplet click sound
                var dropClick: Float = 0.0
                if Float.random(in: 0...1.0) < 0.00025 {
                    dropClick = Float.random(in: 0.05...0.2)
                }
                
                let sample = (pink * 0.055 * swell + dropClick)
                channels[ch][frame] = max(-1.0, min(1.0, sample))
            }
        }
    }
    
    func start() {
        guard !isPlaying, let buffer = audioBuffer else { return }
        playerNode.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        playerNode.play()
        isPlaying = true
    }
    
    func stop() {
        guard isPlaying else { return }
        playerNode.stop()
        isPlaying = false
    }
    
    func setVolume(_ newVolume: Float) {
        self.volume = max(0.0, min(1.0, newVolume))
        playerNode.volume = self.volume
    }
    
    func fadeIn(duration: TimeInterval) {
        if !isPlaying { start() }
        let targetVol = self.volume
        playerNode.volume = 0.0
        
        fadeTimer?.invalidate()
        let steps = 30
        let interval = duration / Double(steps)
        var step = 0
        
        fadeTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
            step += 1
            let progress = Float(step) / Float(steps)
            self?.playerNode.volume = targetVol * progress
            if step >= steps {
                timer.invalidate()
            }
        }
    }
    
    func fadeOut(duration: TimeInterval) {
        guard isPlaying else { return }
        let startVol = playerNode.volume
        
        fadeTimer?.invalidate()
        let steps = 25
        let interval = duration / Double(steps)
        var step = 0
        
        fadeTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
            step += 1
            let progress = 1.0 - (Float(step) / Float(steps))
            self?.playerNode.volume = startVol * progress
            if step >= steps {
                timer.invalidate()
                self?.stop()
            }
        }
    }
    
    func triggerThunderRumble() {
        guard isPlaying else { return }
        let format = audioEngine.mainMixerNode.outputFormat(forBus: 0)
        let sampleRate = Float(format.sampleRate > 0 ? format.sampleRate : 44100.0)
        let duration: Float = 2.5
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        guard let channels = buffer.floatChannelData else { return }
        
        var b0: Float = 0, b1: Float = 0, b2: Float = 0
        for frame in 0..<Int(frameCount) {
            let t = Float(frame) / (sampleRate * duration)
            let envelope = sin(t * Float.pi) * exp(-t * 1.5)
            let white = Float.random(in: -1.0...1.0)
            
            b0 = 0.98 * b0 + white * 0.02
            b1 = 0.98 * b1 + b0 * 0.02
            b2 = 0.98 * b2 + b1 * 0.02
            
            let sample = b2 * envelope * 0.85
            for ch in 0..<Int(format.channelCount) {
                channels[ch][frame] = max(-1.0, min(1.0, sample * volume))
            }
        }
        
        thunderPlayerNode.scheduleBuffer(buffer, completionHandler: nil)
        if !thunderPlayerNode.isPlaying {
            thunderPlayerNode.play()
        }
    }
}
