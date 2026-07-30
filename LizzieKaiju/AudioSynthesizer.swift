import Foundation
import AVFoundation

/// Synthesizes and plays authentic 8-bit retro sound effects (footfalls and Kaiju roars)
/// using procedural PCM audio generation.
final class AudioSynthesizer {
    static let shared = AudioSynthesizer()
    
    private var thudPlayer: AVAudioPlayer?
    private var roarPlayer: AVAudioPlayer?
    
    /// User configurable audio volume (0.0 to 1.0)
    var volumeLevel: Float {
        get {
            let val = UserDefaults.standard.float(forKey: "LizzieVolumeLevel")
            return val > 0 ? val : 0.85
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "LizzieVolumeLevel")
            roarPlayer?.volume = newValue
            thudPlayer?.volume = newValue * 0.7
        }
    }
    
    private init() {
        prepareSounds()
    }
    
    private func prepareSounds() {
        DispatchQueue.global(qos: .userInitiated).async {
            if let thudData = self.generateThudWAV() {
                self.thudPlayer = try? AVAudioPlayer(data: thudData)
                self.thudPlayer?.prepareToPlay()
                self.thudPlayer?.volume = 0.6
            }
            
            if let roarData = self.generateRoarWAV() {
                self.roarPlayer = try? AVAudioPlayer(data: roarData)
                self.roarPlayer?.prepareToPlay()
                self.roarPlayer?.volume = 0.85
            }
        }
    }
    
    /// Plays an 8-bit footfall thud sound effect.
    func playFootstep() {
        DispatchQueue.main.async {
            self.thudPlayer?.currentTime = 0
            self.thudPlayer?.play()
        }
    }
    
    /// Plays an 8-bit Kaiju synth roar sound effect.
    func playRoar() {
        DispatchQueue.main.async {
            self.roarPlayer?.currentTime = 0
            self.roarPlayer?.play()
        }
    }
    
    // MARK: - Procedural Sound Generation
    
    private func generateThudWAV() -> Data? {
        let sampleRate: Float = 22050.0
        let duration: Float = 0.12
        let numSamples = Int(sampleRate * duration)
        
        var samples = [Int16]()
        samples.reserveCapacity(numSamples)
        
        for i in 0..<numSamples {
            let t = Float(i) / sampleRate
            let progress = t / duration
            
            // Frequency sweeps rapidly from 140Hz down to 25Hz
            let freq = 140.0 * exp(-progress * 4.0) + 25.0
            let phase = 2.0 * Float.pi * freq * t
            
            // Square wave with noise burst
            let square = sin(phase) >= 0 ? Float(0.7) : Float(-0.7)
            let noise = (Float.random(in: -1.0...1.0)) * (1.0 - progress)
            let envelope = (1.0 - progress) * (1.0 - progress)
            
            let mixed = (square * 0.7 + noise * 0.3) * envelope
            let clamped = max(-1.0, min(1.0, mixed))
            let pcm = Int16(clamped * 32767.0)
            samples.append(pcm)
        }
        
        return createWAVData(samples: samples, sampleRate: Int32(sampleRate))
    }
    
    private func generateRoarWAV() -> Data? {
        let sampleRate: Float = 22050.0
        let duration: Float = 1.2
        let numSamples = Int(sampleRate * duration)
        
        var samples = [Int16]()
        samples.reserveCapacity(numSamples)
        
        for i in 0..<numSamples {
            let t = Float(i) / sampleRate
            let progress = t / duration
            
            // 8-bit frequency sweep: 280Hz -> 650Hz -> 180Hz
            var freq: Float = 280.0
            if progress < 0.3 {
                freq = 280.0 + (progress / 0.3) * 370.0
            } else {
                freq = 650.0 - ((progress - 0.3) / 0.7) * 470.0
            }
            
            // 8-bit vibrato
            let vibrato = sin(2.0 * Float.pi * 18.0 * t) * 35.0
            let totalFreq = max(80.0, freq + vibrato)
            
            // Pulse wave synthesis + crunch noise
            let phase = 2.0 * Float.pi * totalFreq * t
            let pulse = sin(phase) > 0.1 ? Float(0.65) : Float(-0.65)
            let noise = Float.random(in: -0.6...0.6)
            
            // Envelope with attack, sustain, decay
            var env: Float = 1.0
            if progress < 0.1 {
                env = progress / 0.1
            } else if progress > 0.8 {
                env = (1.0 - progress) / 0.2
            }
            
            let mixed = (pulse * 0.55 + noise * 0.45) * env
            let clamped = max(-1.0, min(1.0, mixed))
            let pcm = Int16(clamped * 32767.0)
            samples.append(pcm)
        }
        
        return createWAVData(samples: samples, sampleRate: Int32(sampleRate))
    }
    
    private func createWAVData(samples: [Int16], sampleRate: Int32) -> Data {
        var data = Data()
        
        let numSamples = UInt32(samples.count)
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let dataSize = numSamples * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let chunkSize = 36 + dataSize
        
        // RIFF Header
        data.append(contentsOf: [UInt8]("RIFF".utf8))
        data.append(contentsOf: withUnsafeBytes(of: chunkSize.littleEndian) { Array($0) })
        data.append(contentsOf: [UInt8]("WAVE".utf8))
        
        // fmt Subchunk
        data.append(contentsOf: [UInt8]("fmt ".utf8))
        data.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) }) // Subchunk1Size (16 for PCM)
        data.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) })  // AudioFormat (1 for PCM)
        data.append(contentsOf: withUnsafeBytes(of: numChannels.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: sampleRate.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Array($0) })
        
        // data Subchunk
        data.append(contentsOf: [UInt8]("data".utf8))
        data.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        
        // Audio Samples
        for sample in samples {
            data.append(contentsOf: withUnsafeBytes(of: sample.littleEndian) { Array($0) })
        }
        
        return data
    }
}
