import Carbon
import OSAKit

struct AppleScriptFailure: Error {
  let number: Int
  let message: String

  var isPermissionDenial: Bool {
    number == -1743
  }
}

protocol AppleScriptHandlers {
  func call(_ aHandlerName: String, with someArguments: [NSAppleEventDescriptor]) throws -> NSAppleEventDescriptor
}

// The handlers of the Music script, each one addressed to a running Music process.
protocol MusicScript {
  func call(_ aHandlerName: String, on aMusicProcess: NSAppleEventDescriptor, with someArguments: [NSAppleEventDescriptor]) throws -> NSAppleEventDescriptor
}

// Runs the handlers through the AppleScript component instead of NSAppleScript, which can't pass execution modes:
// they run with kOSAModeDontReconnect. Without it, AppleScript reconnects to a Music that quit while a handler talked
// to it, that is, launches it again; right after Music quits, its process can still be addressed for a moment.
final class AppleScriptLibrary: MusicScript {
  // Swift doesn't name the type of the component instance, so it's always taken from the language instance.
  private let appleScript: OSALanguageInstance
  private let script: OSAID

  private init(appleScript anAppleScript: OSALanguageInstance, script aScript: OSAID) {
    self.appleScript = anAppleScript
    self.script = aScript
  }

  static func compiled(from aSource: String) throws -> AppleScriptLibrary {
    let appleScript = OSALanguage(forName: "AppleScript")!.sharedLanguageInstance()
    var source = NSAppleEventDescriptor(string: aSource).aeDesc!.pointee
    var script = OSAID(kOSANullScript)

    guard OSACompile(appleScript.componentInstance, &source, Int32(kOSAModeCompileIntoContext), &script) == noErr else {
      throw failure(in: appleScript)
    }

    return AppleScriptLibrary(appleScript: appleScript, script: script)
  }

  private static func failure(in anAppleScript: OSALanguageInstance) -> AppleScriptFailure {
    AppleScriptFailure(
      number: Int(errorDetail(OSType(kOSAErrorNumber), as: typeSInt32, in: anAppleScript)?.int32Value ?? 0),
      message: errorDetail(OSType(kOSAErrorMessage), as: typeUTF8Text, in: anAppleScript)?.stringValue ?? "Unknown AppleScript failure"
    )
  }

  private static func errorDetail(_ aSelector: OSType, as aType: DescType, in anAppleScript: OSALanguageInstance) -> NSAppleEventDescriptor? {
    var detail = AEDesc()

    guard OSAScriptError(anAppleScript.componentInstance, aSelector, aType, &detail) == noErr else {
      return nil
    }

    return NSAppleEventDescriptor(aeDescNoCopy: &detail)
  }

  func call(_ aHandlerName: String, on aMusicProcess: NSAppleEventDescriptor, with someArguments: [NSAppleEventDescriptor]) throws -> NSAppleEventDescriptor {
    // Every handler receives the Music process it talks to as its first parameter.
    let event = subroutineEvent(calling: aHandlerName, with: [aMusicProcess] + someArguments)
    var result = OSAID(kOSANullScript)

    guard OSAExecuteEvent(appleScript.componentInstance, event.aeDesc!, script, Int32(kOSAModeDontReconnect), &result) == noErr else {
      throw Self.failure(in: appleScript)
    }
    guard result != kOSANullScript else {
      return NSAppleEventDescriptor.null()
    }
    defer { OSADispose(appleScript.componentInstance, result) }

    var reply = AEDesc()
    guard OSACoerceToDesc(appleScript.componentInstance, result, typeWildCard, Int32(kOSAModeNull), &reply) == noErr else {
      throw Self.failure(in: appleScript)
    }

    return NSAppleEventDescriptor(aeDescNoCopy: &reply)
  }

  private func subroutineEvent(calling aHandlerName: String, with someArguments: [NSAppleEventDescriptor]) -> NSAppleEventDescriptor {
    let event = NSAppleEventDescriptor(
      eventClass: fourCharacterCode("ascr"),
      eventID: fourCharacterCode("psbr"),
      targetDescriptor: NSAppleEventDescriptor.currentProcess(),
      returnID: AEReturnID(-1),
      transactionID: AETransactionID(0)
    )
    let parameters = NSAppleEventDescriptor.list()
    someArguments.enumerated().forEach { position, argument in
      parameters.insert(argument, at: position + 1)
    }
    // Apple Events identify AppleScript handlers by their lowercased name.
    event.setParam(NSAppleEventDescriptor(string: aHandlerName.lowercased()), forKeyword: fourCharacterCode("snam"))
    event.setParam(parameters, forKeyword: fourCharacterCode("----"))

    return event
  }

  private func fourCharacterCode(_ aCode: String) -> FourCharCode {
    aCode.utf8.reduce(0) { accumulated, character in
      (accumulated << 8) | FourCharCode(character)
    }
  }
}
