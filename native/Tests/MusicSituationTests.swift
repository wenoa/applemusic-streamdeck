import Foundation
import Testing
@testable import MusicBridge

@Suite struct MusicSituationTests {
  let plugin = FakePlugin()

  func music(_ script: FakeMusicScript, running: Bool) -> Music {
    Music.controlling(script, through: FakeMusicApplication(isRunning: running), reportingTo: plugin)
  }

  @Test func reportsClosedMusicWithoutAskingIt() {
    let script = FakeMusicScript()

    music(script, running: false).reportSituation()

    #expect(plugin.events() == [["type": "closed"]])
    #expect(script.handlersCalled() == [])
  }

  @Test func reportsUnauthorizedWhenAutomationIsDenied() {
    let script = FakeMusicScript().failing("snapshot", with: AppleScriptFailure(number: -1743, message: "denied"))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [["type": "unauthorized"]])
  }

  @Test func reportsStoppedWithShuffleAndRepeatOffAndLogsWhenTheSnapshotFails() {
    let script = FakeMusicScript().failing("snapshot", with: AppleScriptFailure(number: -600, message: "gone"))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [["type": "stopped", "shuffle": false, "repeat": "off"]])
    #expect(plugin.logs.count == 1)
  }

  @Test func doesNotOpenAgainAMusicThatQuitsWhileItsSituationIsRead() {
    let application = FakeMusicApplication(isRunning: true)
    let script = FakeMusicScript()
      .replying(to: "snapshot", with: Descriptors.stopped(shuffle: true, repeating: "all"))
      .quittingMusic(application, during: "snapshot")
    let music = Music.controlling(script, through: application, reportingTo: plugin)

    music.reportSituation()
    music.reportSituation()

    #expect(plugin.events() == [["type": "stopped", "shuffle": false, "repeat": "off"], ["type": "closed"]])
  }

  @Test(arguments: [(true, "all"), (false, "one")]) func reportsTheShuffleAndRepeatOfAStoppedPlayer(shuffle: Bool, repetition: String) {
    let script = FakeMusicScript().replying(to: "snapshot", with: Descriptors.stopped(shuffle: shuffle, repeating: repetition))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [["type": "stopped", "shuffle": shuffle, "repeat": repetition]])
  }

  @Test func reportsAPlayerInAnUnknownStateAsStoppedWithItsShuffleAndRepeat() {
    let script = FakeMusicScript().replying(
      to: "snapshot",
      with: Descriptors.snapshot("fast forwarding", shuffle: true, repeating: "one", track: "A1", favorited: false, artist: "Soda", album: "Signos")
    )

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [["type": "stopped", "shuffle": true, "repeat": "one"]])
  }

  @Test(arguments: ["playing", "paused"]) func reportsTheShuffleRepeatAndTrackOfThePlayer(state: String) {
    let script = FakeMusicScript().replying(
      to: "snapshot",
      with: Descriptors.snapshot(state, shuffle: true, repeating: "all", track: "A1", favorited: true, artist: "Soda", album: "Signos")
    )

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [[
      "type": state,
      "shuffle": true,
      "repeat": "all",
      "track": [
        "id": "A1",
        "favorited": true,
        "artist": "Soda",
        "album": "Signos",
      ],
    ]])
  }

  @Test func includesTheCoverOfThePlayingTrack() throws {
    let artwork = try Artworks.png(red: 1)
    let script = FakeMusicScript()
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "A1", favorited: false, artist: "Soda", album: "Signos")
      )
      .replying(to: "artworkOfCurrentTrack", with: try Descriptors.artwork(of: "A1", artwork))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [[
      "type": "playing",
      "shuffle": false,
      "repeat": "off",
      "track": ["id": "A1", "favorited": false, "artist": "Soda", "album": "Signos", "artwork": try KeyImage.cover(from: artwork).dataURI],
    ]])
  }

  @Test func leavesOutTheCoverOfAnotherTrack() throws {
    let script = FakeMusicScript()
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "A1", favorited: false, artist: "Soda", album: "Signos")
      )
      .replying(to: "artworkOfCurrentTrack", with: try Descriptors.artwork(of: "B2", try Artworks.png(red: 1)))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [[
      "type": "playing",
      "shuffle": false,
      "repeat": "off",
      "track": ["id": "A1", "favorited": false, "artist": "Soda", "album": "Signos"],
    ]])
  }

  @Test func leavesOutACoverThatIsNotAnImage() throws {
    let script = FakeMusicScript()
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "A1", favorited: false, artist: "Soda", album: "Signos")
      )
      .replying(to: "artworkOfCurrentTrack", with: try Descriptors.artwork(of: "A1", Artworks.notAnImage))

    music(script, running: true).reportSituation()

    #expect(plugin.events() == [[
      "type": "playing",
      "shuffle": false,
      "repeat": "off",
      "track": ["id": "A1", "favorited": false, "artist": "Soda", "album": "Signos"],
    ]])
  }

  @Test func fetchesTheCoverOnlyWhenTheTrackChanges() throws {
    let artwork = try Artworks.png(red: 1)
    let script = FakeMusicScript()
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "A1", favorited: false, artist: "Soda", album: "Signos")
      )
      .replying(to: "artworkOfCurrentTrack", with: try Descriptors.artwork(of: "A1", artwork))
    let music = music(script, running: true)
    music.reportSituation()

    _ = script.replying(
      to: "snapshot",
      with: Descriptors.snapshot("paused", shuffle: false, repeating: "off", track: "A1", favorited: true, artist: "Soda", album: "Signos")
    )
    music.reportSituation()
    _ = script
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "B2", favorited: false, artist: "Soda", album: "Signos")
      )
      .replying(to: "artworkOfCurrentTrack", with: try Descriptors.artwork(of: "B2", try Artworks.png(red: 0.5)))
    music.reportSituation()

    #expect(script.callsTo("artworkOfCurrentTrack") == 2)
    #expect(plugin.events()[1] == [
      "type": "paused",
      "shuffle": false,
      "repeat": "off",
      "track": ["id": "A1", "favorited": true, "artist": "Soda", "album": "Signos", "artwork": try KeyImage.cover(from: artwork).dataURI],
    ])
  }

  @Test func asksForAMissingCoverOnEveryCheck() {
    let script = FakeMusicScript()
      .replying(
        to: "snapshot",
        with: Descriptors.snapshot("playing", shuffle: false, repeating: "off", track: "A1", favorited: false, artist: "Soda", album: "Signos")
      )
    let music = music(script, running: true)

    music.reportSituation()
    music.reportSituation()

    #expect(script.callsTo("artworkOfCurrentTrack") == 2)
  }

  @Test func reportsTheSituationOnlyWhenItChanged() {
    let script = FakeMusicScript().replying(to: "snapshot", with: Descriptors.stopped(shuffle: false, repeating: "off"))
    let music = music(script, running: true)

    music.reportSituation()
    music.reportSituation()

    #expect(plugin.events() == [["type": "stopped", "shuffle": false, "repeat": "off"]])
  }
}
