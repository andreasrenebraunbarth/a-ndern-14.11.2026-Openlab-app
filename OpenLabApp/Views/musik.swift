//
//  musik.swift
//  OpenLabApp
//
//  Created by deas on 25.08.26.
//

import SwiftUI
import AVFoundation

// MARK: - Audio Player Manager
@MainActor
final class AudioPlayerManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isPlaying: Bool = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    /// true, solange der Nutzer den Slider zieht – dann überschreibt der Timer currentTime nicht.
    @Published var isScrubbing: Bool = false

    private var player: AVAudioPlayer?
    private var timer: Timer?

    var isLoaded: Bool { player != nil }

    func load(resource name: String, withExtension ext: String) {
        stop()

        #if os(iOS)
        // AVAudioSession gibt es nur auf iOS/iPadOS/tvOS/watchOS – nicht auf macOS.
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            print("Failed to configure/activate audio session: \(error)")
        }
        #endif

        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            print("Audio file not found: \(name).\(ext)")
            return
        }
        do {
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.prepareToPlay()
            player = newPlayer
            duration = newPlayer.duration
            currentTime = 0
            isPlaying = false
        } catch {
            print("Failed to load audio: \(error)")
        }
    }

    func play() {
        guard let player else { return }
        player.play()
        isPlaying = true
        startTimer()
    }

    func pause() {
        guard let player else { return }
        player.pause()
        isPlaying = false
        stopTimer()
    }

    func stop() {
        player?.stop()
        player?.currentTime = 0
        isPlaying = false
        stopTimer()
        currentTime = 0
    }

    func seek(to time: Double) {
        guard let player else { return }
        let clamped = max(0, min(time, player.duration))
        player.currentTime = clamped
        currentTime = clamped
    }

    private func startTimer() {
        stopTimer()
        // Timer(...) statt scheduledTimer(...): sonst wird er doppelt in den RunLoop eingetragen.
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let player = self.player else { return }
                if !self.isScrubbing {
                    self.currentTime = player.currentTime
                }
                if !player.isPlaying {
                    self.isPlaying = false
                    self.stopTimer()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.stopTimer()
            self.currentTime = 0
        }
    }
}

// MARK: - View
struct Musik: View {
    @StateObject private var audio = AudioPlayerManager()

    var body: some View {
        VStack(spacing: 24) {
            Text("Musik Player")
                .font(.largeTitle)
                .bold()

            // Track info (replace with your metadata as needed)
            VStack(spacing: 4) {
                Text("Demo Track")
                    .font(.title3)
                Text("Artist")
                    .foregroundStyle(.secondary)
            }

            // Progress slider: erst beim Loslassen spulen, nicht bei jedem Zwischenwert
            VStack {
                Slider(value: $audio.currentTime,
                       in: 0...max(audio.duration, 1)) { editing in
                    audio.isScrubbing = editing
                    if !editing { audio.seek(to: audio.currentTime) }
                }
                .disabled(audio.duration == 0)

                HStack {
                    Text(timeString(audio.currentTime))
                        .font(.caption).monospacedDigit()
                    Spacer()
                    Text(timeString(audio.duration))
                        .font(.caption).monospacedDigit()
                }
            }

            // Controls
            HStack(spacing: 32) {
                Button {
                    audio.seek(to: max(audio.currentTime - 10, 0))
                } label: {
                    Image(systemName: "gobackward.10")
                        .font(.title)
                }
                .disabled(audio.duration == 0)

                Button {
                    if audio.isPlaying { audio.pause() } else { audio.play() }
                } label: {
                    Image(systemName: audio.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                }
                .disabled(audio.duration == 0)

                Button {
                    audio.seek(to: min(audio.currentTime + 10, audio.duration))
                } label: {
                    Image(systemName: "goforward.10")
                        .font(.title)
                }
                .disabled(audio.duration == 0)
            }

            Spacer()
        }
        .padding()
        .onAppear {
            // Nur beim ersten Erscheinen laden – sonst wird die Wiedergabe bei jeder Rückkehr zurückgesetzt.
            if !audio.isLoaded {
                audio.load(resource: "demo", withExtension: "mp3")
            }
        }
        .onDisappear {
            // Stoppt auch den Timer, damit er nicht weiterläuft.
            audio.pause()
        }
        .navigationTitle("Musik")
    }

    private func timeString(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

#Preview {
    NavigationStack { Musik() }
}
