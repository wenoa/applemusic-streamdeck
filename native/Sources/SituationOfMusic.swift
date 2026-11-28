import Foundation

final class SituationOfMusic {
  private let script: AppleScriptHandlers
  private let currentTrackArtwork: CurrentTrackArtwork
  private let plugin: PluginConnection

  init(script aScript: AppleScriptHandlers, currentTrackArtwork aCurrentTrackArtwork: CurrentTrackArtwork, plugin aPlugin: PluginConnection) {
    self.script = aScript
    self.currentTrackArtwork = aCurrentTrackArtwork
    self.plugin = aPlugin
  }

  func current() -> Situation {
    do {
      return try situation(from: try script.call("snapshot", with: []))
    } catch is MusicIsClosed {
      return ClosedMusic()
    } catch let failure as AppleScriptFailure where failure.isPermissionDenial {
      return UnauthorizedMusic()
    } catch {
      plugin.log("snapshot failed: \(error)")
      return StoppedPlayer(modes: PlaybackModes(shuffle: false, repetition: "off"))
    }
  }

  // The snapshot starts with the state of the player, its shuffle and its repeat; "playing" and "paused" follow them
  // with their track.
  private func situation(from aSnapshot: NSAppleEventDescriptor) throws -> Situation {
    let modes = PlaybackModes(shuffle: try aSnapshot.item(at: 2).flag(), repetition: try aSnapshot.text(at: 3))
    let situations: [String: () throws -> Situation] = [
      "playing": { PlayingPlayer(modes: modes, track: try self.track(in: aSnapshot)) },
      "paused": { PausedPlayer(modes: modes, track: try self.track(in: aSnapshot)) },
    ]

    return try situations[try aSnapshot.text(at: 1), default: { StoppedPlayer(modes: modes) }]()
  }

  private func track(in aSnapshot: NSAppleEventDescriptor) throws -> Track {
    let trackIdentifier = try aSnapshot.text(at: 4)

    return Track(
      identifier: trackIdentifier,
      favorited: try aSnapshot.item(at: 5).flag(),
      artist: try aSnapshot.text(at: 6),
      album: try aSnapshot.text(at: 7),
      artwork: currentTrackArtwork.artwork(ofTrackIdentifiedBy: trackIdentifier)
    )
  }
}
