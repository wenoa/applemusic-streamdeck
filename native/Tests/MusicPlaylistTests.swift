import AppKit
import Testing
@testable import MusicBridge

@Suite struct MusicPlaylistTests {
  let plugin = FakePlugin()

  func execute(_ message: String, on script: FakeMusicScript, running: Bool) {
    PluginCommandRegistry()
      .command(from: Data(message.utf8))
      .execute(on: Music.controlling(script, through: FakeMusicApplication(isRunning: running), reportingTo: plugin))
  }

  func description(name: String, artworks: [Data]) throws -> NSAppleEventDescriptor {
    Descriptors.list([Descriptors.text(name), Descriptors.list(try artworks.map(Descriptors.data))])
  }

  @Test func listsThePlaylists() {
    let script = FakeMusicScript().replying(to: "listPlaylists", with: Descriptors.list([
      Descriptors.list([Descriptors.text("26C1"), Descriptors.text("9A0F")]),
      Descriptors.list([Descriptors.text("Work"), Descriptors.text("Road")]),
    ]))

    execute(#"{"command": "listPlaylists"}"#, on: script, running: true)

    #expect(plugin.events() == [[
      "type": "playlists",
      "playlists": [
        ["id": "26C1", "name": "Work"],
        ["id": "9A0F", "name": "Road"],
      ],
    ]])
  }

  @Test func leavesOutPlaylistsWithoutName() {
    let script = FakeMusicScript().replying(to: "listPlaylists", with: Descriptors.list([
      Descriptors.list([Descriptors.text("26C1"), Descriptors.text("9A0F")]),
      Descriptors.list([Descriptors.text("Work")]),
    ]))

    execute(#"{"command": "listPlaylists"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlists", "playlists": [["id": "26C1", "name": "Work"]]]])
  }

  @Test func listsNoPlaylistsWhenMusicHasNone() {
    let script = FakeMusicScript().replying(to: "listPlaylists", with: Descriptors.list([Descriptors.list([]), Descriptors.list([])]))

    execute(#"{"command": "listPlaylists"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlists", "playlists": []]])
  }

  @Test func listsNoPlaylistsWhenMusicIsClosed() {
    let script = FakeMusicScript()

    execute(#"{"command": "listPlaylists"}"#, on: script, running: false)

    #expect(plugin.events() == [["type": "playlists", "playlists": []]])
    #expect(script.handlersCalled() == [])
  }

  @Test func listsNoPlaylistsWhenMusicFailsToListThem() {
    let script = FakeMusicScript().failing("listPlaylists", with: AppleScriptFailure(number: -1728, message: "no playlists"))

    execute(#"{"command": "listPlaylists"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlists", "playlists": []]])
  }

  @Test func reportsAPlaylistUnavailableWhenMusicIsClosed() {
    let script = FakeMusicScript()

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: false)

    #expect(plugin.events() == [["type": "playlistUnavailable", "id": "26C1"]])
    #expect(script.handlersCalled() == [])
  }

  @Test func asksForTheArtworksOfTheMosaic() throws {
    let script = FakeMusicScript()

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: true)

    let arguments = script.arguments(ofCallsTo: "describePlaylist")
    #expect(try arguments.map { argumentsOfCall in try argumentsOfCall[0].text() } == ["26C1"])
    #expect(arguments.map { argumentsOfCall in argumentsOfCall.dropFirst().map { argument in argument.int32Value } } == [[4, 50]])
  }

  @Test(arguments: [1, 3, 4]) func describesThePlaylistWithItsCover(artworks: Int) throws {
    let artworks = try (0..<artworks).map { position in try Artworks.png(red: CGFloat(position) / 4) }
    let script = FakeMusicScript().replying(to: "describePlaylist", with: try description(name: "Work", artworks: artworks))

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: true)

    #expect(plugin.events() == [[
      "type": "playlist",
      "playlist": ["id": "26C1", "name": "Work", "artwork": try KeyImage.mosaic(from: artworks).dataURI],
    ]])
  }

  static let quadrants = [(x: 36, y: 36), (x: 108, y: 36), (x: 36, y: 108), (x: 108, y: 108)]

  @Test func coversThePlaylistWithAMosaicOfItsFirstFourArtworks() throws {
    let mosaic = try KeyImage.mosaic(from: [1, 0.75, 0.5, 0.25].map { red in try Artworks.png(red: red) })

    #expect(try Artworks.reds(of: mosaic, at: Self.quadrants) == [4, 3, 2, 1])
  }

  @Test func coversThePlaylistWithItsFirstArtworkWhenItHasLessThanFour() throws {
    let mosaic = try KeyImage.mosaic(from: [1, 0.75, 0.5].map { red in try Artworks.png(red: red) })

    #expect(try Artworks.reds(of: mosaic, at: Self.quadrants) == [4, 4, 4, 4])
  }

  @Test func describesThePlaylistByNameWhenItHasNoCover() throws {
    let script = FakeMusicScript().replying(to: "describePlaylist", with: try description(name: "Work", artworks: [Artworks.notAnImage]))

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlist", "playlist": ["id": "26C1", "name": "Work"]]])
  }

  @Test func describesThePlaylistByNameWhenItHasNoTracks() throws {
    let script = FakeMusicScript().replying(to: "describePlaylist", with: try description(name: "Work", artworks: []))

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlist", "playlist": ["id": "26C1", "name": "Work"]]])
  }

  @Test func identifiesThePlaylistWhenMusicCanNotDescribeIt() {
    let script = FakeMusicScript().failing("describePlaylist", with: AppleScriptFailure(number: -1728, message: "no playlist"))

    execute(#"{"command": "describePlaylist", "playlist": "26C1"}"#, on: script, running: true)

    #expect(plugin.events() == [["type": "playlist", "playlist": ["id": "26C1"]]])
  }
}
