import AppKit

struct UnreadableArtwork: Error {
}

struct KeyImage {
  private static let side = 144

  let dataURI: String

  func describeAsArtwork(_ aDescription: [String: Any]) -> [String: Any] {
    aDescription.merging(["artwork": dataURI]) { _, artwork in artwork }
  }

  static func cover(from someArtworkData: Data) throws -> KeyImage {
    try mosaic(from: [someArtworkData])
  }

  // A single artwork when there are fewer than four.
  static func mosaic(from someArtworksData: [Data]) throws -> KeyImage {
    let artworks = someArtworksData.compactMap(NSImage.init(data:))

    guard !artworks.isEmpty else {
      throw UnreadableArtwork()
    }

    return try drawn { canvas in
      zip(artworks, areas(in: canvas, forArtworks: artworks.count)).forEach { artwork, area in
        draw(artwork, in: area)
      }
    }
  }

  private static func areas(in aCanvas: NSRect, forArtworks anArtworkCount: Int) -> [NSRect] {
    guard anArtworkCount >= 4 else {
      return [aCanvas]
    }

    let half = aCanvas.width / 2

    return [
      NSRect(x: 0, y: half, width: half, height: half),
      NSRect(x: half, y: half, width: half, height: half),
      NSRect(x: 0, y: 0, width: half, height: half),
      NSRect(x: half, y: 0, width: half, height: half),
    ]
  }

  private static func drawn(_ aDrawing: @escaping (NSRect) -> Void) throws -> KeyImage {
    let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { canvas in
      aDrawing(canvas)
      return true
    }

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
      throw UnreadableArtwork()
    }

    return KeyImage(dataURI: "data:image/png;base64,\(png.base64EncodedString())")
  }

  private static func draw(_ anArtwork: NSImage, in anArea: NSRect) {
    let scale = max(anArea.width / anArtwork.size.width, anArea.height / anArtwork.size.height)
    let croppedSize = NSSize(width: anArea.width / scale, height: anArea.height / scale)
    let croppedRegion = NSRect(
      x: (anArtwork.size.width - croppedSize.width) / 2,
      y: (anArtwork.size.height - croppedSize.height) / 2,
      width: croppedSize.width,
      height: croppedSize.height
    )
    anArtwork.draw(
      in: anArea,
      from: croppedRegion,
      operation: .copy,
      fraction: 1,
      respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue]
    )
  }
}
