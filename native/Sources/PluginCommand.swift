import Foundation

// Decoded from the plugin's message, with its parameters.
protocol PluginCommand: Decodable {
  func execute(on aMusic: Music)
}

struct OpenMusicCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.open()
  }
}

struct RevealAutomationPermissionCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.revealAutomationPermission()
  }
}

struct TogglePlaybackCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.togglePlayback()
  }
}

struct SkipToNextTrackCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.skipToNextTrack()
  }
}

struct ReturnToPreviousTrackCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.returnToPreviousTrack()
  }
}

struct ToggleFavoriteCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.toggleFavoriteOfCurrentTrack()
  }
}

struct ToggleShuffleCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.toggleShuffle()
  }
}

struct ChangeRepeatCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.changeRepeat()
  }
}

struct ChangeVolumeCommand: PluginCommand {
  let percentagePoints: Int

  func execute(on aMusic: Music) {
    aMusic.changeVolume(by: percentagePoints)
  }
}

struct PlayPlaylistCommand: PluginCommand {
  let playlist: String

  func execute(on aMusic: Music) {
    aMusic.play(playlistIdentifier: playlist)
  }
}

struct ListPlaylistsCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.reportPlaylists()
  }
}

struct DescribePlaylistCommand: PluginCommand {
  let playlist: String

  func execute(on aMusic: Music) {
    aMusic.reportPlaylist(identifiedBy: playlist)
  }
}

struct ReportSituationCommand: PluginCommand {
  func execute(on aMusic: Music) {
    aMusic.reportSituation()
  }
}

struct IgnoredCommand: PluginCommand {
  func execute(on aMusic: Music) {
  }
}

struct PluginCommandRegistry {
  private struct NamedCommand: Decodable {
    let command: String
  }

  private let commands: [String: PluginCommand.Type] = [
    "open": OpenMusicCommand.self,
    "revealAutomationPermission": RevealAutomationPermissionCommand.self,
    "togglePlayback": TogglePlaybackCommand.self,
    "skipToNextTrack": SkipToNextTrackCommand.self,
    "returnToPreviousTrack": ReturnToPreviousTrackCommand.self,
    "toggleFavorite": ToggleFavoriteCommand.self,
    "toggleShuffle": ToggleShuffleCommand.self,
    "changeRepeat": ChangeRepeatCommand.self,
    "changeVolume": ChangeVolumeCommand.self,
    "playPlaylist": PlayPlaylistCommand.self,
    "listPlaylists": ListPlaylistsCommand.self,
    "describePlaylist": DescribePlaylistCommand.self,
    "reportSituation": ReportSituationCommand.self,
  ]

  // A message that isn't a known command, or whose parameter is missing or of another kind, is ignored.
  func command(from aMessage: Data) -> PluginCommand {
    do {
      let name = try JSONDecoder().decode(NamedCommand.self, from: aMessage).command

      return try JSONDecoder().decode(commands[name, default: IgnoredCommand.self], from: aMessage)
    } catch {
      return IgnoredCommand()
    }
  }
}
