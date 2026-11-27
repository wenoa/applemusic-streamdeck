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
      return StoppedPlayer()
    }
  }

  // The snapshot starts with the state of the player; "playing" and "paused" follow it with their track.
  private func situation(from aSnapshot: NSAppleEventDescriptor) throws -> Situation {
    let situations: [String: () throws -> Situation] = [
      "playing": { PlayingPlayer(track: try self.track(in: aSnapshot)) },
      "paused": { PausedPlayer(track: try self.track(in: aSnapshot)) },
    ]

    return try situations[try aSnapshot.text(at: 1), default: { StoppedPlayer() }]()
  }

  private func track(in aSnapshot: NSAppleEventDescriptor) throws -> Track {
    let trackIdentifier = try aSnapshot.text(at: 2)

    return Track(
      identifier: trackIdentifier,
      favorited: try aSnapshot.item(at: 3).flag(),
      artist: try aSnapshot.text(at: 4),
      album: try aSnapshot.text(at: 5),
      artwork: currentTrackArtwork.artwork(ofTrackIdentifiedBy: trackIdentifier)
    )
  }
}
