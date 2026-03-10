import AVFoundation
import SwiftUI

struct LofiStation: Identifiable {
    let id = UUID()
    let name: String
    let url: URL
    let emoji: String
}

@MainActor
class LofiPlayer: ObservableObject {
    @Published var isPlaying = false
    @Published var currentStation: LofiStation?
    @Published var volume: Float = 0.4

    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?

    let stations: [LofiStation] = [
        LofiStation(
            name: "Lofi Hip Hop",
            url: URL(string: "https://play.streamafrica.net/lofiradio")!,
            emoji: "🎧"
        ),
        LofiStation(
            name: "Chillhop",
            url: URL(string: "https://streams.fluxfm.de/Chillhop/mp3-128/streams.fluxfm.de/")!,
            emoji: "☕"
        ),
        LofiStation(
            name: "Jazz Vibes",
            url: URL(string: "https://streaming.radio.co/s774887f7b/listen")!,
            emoji: "🎷"
        ),
        LofiStation(
            name: "Study Beats",
            url: URL(string: "https://streams.fluxfm.de/Chillhop/mp3-128/streams.fluxfm.de/")!,
            emoji: "📚"
        ),
    ]

    func play(station: LofiStation? = nil) {
        let stationToPlay = station ?? currentStation ?? stations.first!
        currentStation = stationToPlay

        stop()
        playerItem = AVPlayerItem(url: stationToPlay.url)
        player = AVPlayer(playerItem: playerItem)
        player?.volume = volume
        player?.play()
        isPlaying = true
    }

    func stop() {
        player?.pause()
        player = nil
        playerItem = nil
        isPlaying = false
    }

    func toggle() {
        if isPlaying {
            stop()
        } else {
            play()
        }
    }

    func setVolume(_ vol: Float) {
        volume = vol
        player?.volume = vol
    }

    func nextStation() {
        guard let current = currentStation,
              let idx = stations.firstIndex(where: { $0.id == current.id }) else {
            play(station: stations.first)
            return
        }
        let next = stations[(idx + 1) % stations.count]
        play(station: next)
    }
}
