import AppKit
@testable import MusicBridge

final class FakeMusicScript: MusicScript {
  private var replies: [String: NSAppleEventDescriptor] = [:]
  // What happens to a handler before it replies: it fails, or Music quits during it.
  private var interruptions: [String: () throws -> Void] = [:]
  private var calls: [(handler: String, arguments: [NSAppleEventDescriptor])] = []

  func replying(to handlerName: String, with reply: NSAppleEventDescriptor) -> FakeMusicScript {
    replies[handlerName] = reply

    return self
  }

  func failing(_ handlerName: String, with failure: AppleScriptFailure) -> FakeMusicScript {
    interruptions[handlerName] = { throw failure }

    return self
  }

  // Music quits between two of the Apple Events of that handler, the next time it runs.
  func quittingMusic(_ application: FakeMusicApplication, during handlerName: String) -> FakeMusicScript {
    // Like AppleScript: the events left in the handler fail, because the process they are addressed to quit.
    interruptions[handlerName] = { [unowned self] in
      interruptions[handlerName] = {}
      application.quit()
      throw AppleScriptFailure(number: -609, message: "Connection is invalid.")
    }

    return self
  }

  func call(_ handlerName: String, on aMusicProcess: NSAppleEventDescriptor, with arguments: [NSAppleEventDescriptor]) throws -> NSAppleEventDescriptor {
    calls.append((handler: handlerName, arguments: arguments))

    guard aMusicProcess == FakeMusicApplication.process else {
      throw AppleScriptFailure(number: -600, message: "Application isn't running.")
    }

    try interruptions[handlerName, default: {}]()

    return replies[handlerName, default: NSAppleEventDescriptor.null()]
  }

  func callsTo(_ handlerName: String) -> Int {
    calls.filter { call in call.handler == handlerName }.count
  }

  func handlersCalled() -> [String] {
    calls.map { call in call.handler }
  }

  func arguments(ofCallsTo handlerName: String) -> [[NSAppleEventDescriptor]] {
    calls
      .filter { call in call.handler == handlerName }
      .map { call in call.arguments }
  }
}

final class FakeMusicApplication: MusicApplication {
  static let process = NSAppleEventDescriptor(processIdentifier: 4242)

  private var isRunning: Bool
  private(set) var openings = 0
  private(set) var automationPermissionRevelations = 0

  init(isRunning: Bool) {
    self.isRunning = isRunning
  }

  func runningProcess() throws -> NSAppleEventDescriptor {
    guard isRunning else {
      throw MusicIsClosed()
    }

    return Self.process
  }

  func open() {
    openings += 1
  }

  func quit() {
    isRunning = false
  }

  func revealAutomationPermission() {
    automationPermissionRevelations += 1
  }
}

final class FakePlugin: PluginConnection {
  private var reportedEvents: [NSDictionary] = []
  private(set) var logs: [String] = []

  func report(_ anEvent: PluginEvent) {
    reportedEvents.append(NSDictionary(dictionary: anEvent.event()))
  }

  func log(_ message: String) {
    logs.append(message)
  }

  func events() -> [NSDictionary] {
    reportedEvents
  }
}

enum Descriptors {
  static func list(_ items: [NSAppleEventDescriptor]) -> NSAppleEventDescriptor {
    let list = NSAppleEventDescriptor.list()
    items.enumerated().forEach { position, item in
      list.insert(item, at: position + 1)
    }

    return list
  }

  static func text(_ text: String) -> NSAppleEventDescriptor {
    NSAppleEventDescriptor(string: text)
  }

  static func boolean(_ boolean: Bool) -> NSAppleEventDescriptor {
    NSAppleEventDescriptor(boolean: boolean)
  }

  static func data(_ data: Data) throws -> NSAppleEventDescriptor {
    guard let descriptor = NSAppleEventDescriptor(descriptorType: typeData, data: data) else {
      throw UnexpectedReply()
    }

    return descriptor
  }

  static func stopped(shuffle aShuffle: Bool, repeating aRepetition: String) -> NSAppleEventDescriptor {
    list([text("stopped"), boolean(aShuffle), text(aRepetition)])
  }

  static func snapshot(
    _ aState: String,
    shuffle aShuffle: Bool,
    repeating aRepetition: String,
    track aTrack: String,
    favorited aFavorite: Bool,
    artist anArtist: String,
    album anAlbum: String
  ) -> NSAppleEventDescriptor {
    list([text(aState), boolean(aShuffle), text(aRepetition), text(aTrack), boolean(aFavorite), text(anArtist), text(anAlbum)])
  }

  static func artwork(of track: String, _ artwork: Data) throws -> NSAppleEventDescriptor {
    list([text(track), try data(artwork)])
  }
}

enum Artworks {
  // A 4x4 image of that red, with the blue that's left.
  static func png(red: CGFloat) throws -> Data {
    let image = NSImage(size: NSSize(width: 4, height: 4), flipped: false) { canvas in
      NSColor(deviceRed: red, green: 0, blue: 1 - red, alpha: 1).setFill()
      canvas.fill()
      return true
    }

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
      throw UnreadableArtwork()
    }

    return png
  }

  // The red of the image at each point, from 0 to 4.
  static func reds(of anImage: KeyImage, at somePoints: [(x: Int, y: Int)]) throws -> [Int] {
    guard let png = Data(base64Encoded: String(anImage.dataURI.dropFirst("data:image/png;base64,".count))),
          let bitmap = NSBitmapImageRep(data: png) else {
      throw UnreadableArtwork()
    }

    return somePoints.map { point in
      var pixel = [Int](repeating: 0, count: 4)
      bitmap.getPixel(&pixel, atX: point.x, y: point.y)

      return Int((Double(pixel[0]) / 255 * 4).rounded())
    }
  }

  static let notAnImage = Data("not an image".utf8)
}
