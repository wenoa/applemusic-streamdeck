// Fetched only when the track changes, or on every check while it's missing.
final class CurrentTrackArtwork {
  private let script: AppleScriptHandlers
  private var rememberedArtwork: TrackArtwork = MissingTrackArtwork()

  init(script aScript: AppleScriptHandlers) {
    self.script = aScript
  }

  func artwork(ofTrackIdentifiedBy aTrackIdentifier: String) -> TrackArtwork {
    if !rememberedArtwork.belongs(to: aTrackIdentifier) {
      rememberedArtwork = fetchedArtwork(ofTrackIdentifiedBy: aTrackIdentifier)
    }

    return rememberedArtwork
  }

  private func fetchedArtwork(ofTrackIdentifiedBy aTrackIdentifier: String) -> TrackArtwork {
    do {
      let reply = try script.call("artworkOfCurrentTrack", with: [])

      // The track may have changed between the snapshot and this request.
      guard try reply.text(at: 1) == aTrackIdentifier else {
        return MissingTrackArtwork()
      }

      return FoundTrackArtwork(trackIdentifier: aTrackIdentifier, image: try KeyImage.cover(from: try reply.item(at: 2).data))
    } catch {
      return MissingTrackArtwork()
    }
  }
}
