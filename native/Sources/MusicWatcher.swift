import AppKit
import Combine

// Music's situation is checked on every change of its player and every time an application launches or quits:
// Music only reports it when it changed.
final class MusicWatcher {
  // Music announces every track and playback change with this undocumented distributed notification.
  private static let playerInformation = Notification.Name("com.apple.Music.playerInfo")

  private let music: Music
  private var subscriptions: [AnyCancellable] = []

  init(music aMusic: Music) {
    self.music = aMusic
  }

  func startWatching() {
    subscriptions = [
      DistributedNotificationCenter.default().publisher(for: Self.playerInformation),
      NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didLaunchApplicationNotification),
      NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didTerminateApplicationNotification),
    ].map { notifications in
      notifications
        .receive(on: RunLoop.main)
        .sink { _ in self.music.reportSituation() }
    }
  }
}
