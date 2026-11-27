import Foundation

final class PlaylistLibrary {
  private static let artworksInMosaic = 4
  private static let tracksExaminedForMosaic = 50

  private let script: AppleScriptHandlers

  init(script aScript: AppleScriptHandlers) {
    self.script = aScript
  }

  func all() -> UserPlaylists {
    do {
      let reply = try script.call("listPlaylists", with: [])

      let identifiers = try reply.item(at: 1).items().map { identifier in try identifier.text() }
      let names = try reply.item(at: 2).items().map { name in try name.text() }

      return UserPlaylists(playlists: zip(identifiers, names).map { identifier, name in
        UserPlaylist(identifier: identifier, name: name)
      })
    } catch {
      return UserPlaylists(playlists: [])
    }
  }

  func description(ofPlaylistIdentifiedBy aPlaylistIdentifier: String) -> PluginEvent {
    do {
      let reply = try script.call("describePlaylist", with: [
        NSAppleEventDescriptor(string: aPlaylistIdentifier),
        NSAppleEventDescriptor(int32: Int32(Self.artworksInMosaic)),
        NSAppleEventDescriptor(int32: Int32(Self.tracksExaminedForMosaic)),
      ])

      return DescribedPlaylist(identifier: aPlaylistIdentifier, name: try reply.text(at: 1), cover: cover(from: try reply.item(at: 2)))
    } catch is MusicIsClosed {
      return UnavailablePlaylist(identifier: aPlaylistIdentifier)
    } catch {
      return UndescribedPlaylist(identifier: aPlaylistIdentifier)
    }
  }

  private func cover(from someArtworks: NSAppleEventDescriptor) -> PlaylistCover {
    do {
      return MosaicPlaylistCover(image: try KeyImage.mosaic(from: someArtworks.items().map { artwork in artwork.data }))
    } catch {
      return MissingPlaylistCover()
    }
  }
}
