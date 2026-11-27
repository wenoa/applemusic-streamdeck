import Foundation

protocol PluginConnection {
  func report(_ anEvent: PluginEvent)

  func log(_ aMessage: String)
}

final class PluginChannel: PluginConnection {
  private var incompleteLine = ""

  func report(_ anEvent: PluginEvent) {
    do {
      FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: anEvent.event(), options: [.sortedKeys]) + Data("\n".utf8))
    } catch {
      log("Could not report \(anEvent.event()): \(error)")
    }
  }

  func log(_ aMessage: String) {
    FileHandle.standardError.write(Data("\(aMessage)\n".utf8))
  }

  // Each line the plugin sends is one message.
  func listen(_ aReceiver: @escaping (Data) -> Void) {
    FileHandle.standardInput.readabilityHandler = { input in
      let data = input.availableData

      // The plugin closed our input: it is gone, and so are we.
      guard !data.isEmpty else {
        exit(0)
      }

      DispatchQueue.main.async {
        self.completeLines(with: String(decoding: data, as: UTF8.self)).forEach { line in
          aReceiver(Data(line.utf8))
        }
      }
    }
  }

  private func completeLines(with aChunk: String) -> [String] {
    var lines = (incompleteLine + aChunk).components(separatedBy: "\n")
    incompleteLine = lines.removeLast()

    return lines.filter { line in !line.trimmingCharacters(in: .whitespaces).isEmpty }
  }
}
