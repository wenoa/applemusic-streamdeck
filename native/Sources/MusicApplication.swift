import AppKit

protocol MusicApplication {
  // The running Music process, the one Apple Events are sent to; MusicIsClosed while Music is closed.
  func runningProcess() throws -> NSAppleEventDescriptor

  func open()

  func revealAutomationPermission()
}

struct InstalledMusicApplication: MusicApplication {
  private static let bundleIdentifier = "com.apple.Music"
  // Music is a system application: it's always there.
  private static let application = URL(fileURLWithPath: "/System/Applications/Music.app")
  private static let automationSettings = "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"

  // AppleScript addresses a process by its serial number; the conversion fails once the process is gone.
  func runningProcess() throws -> NSAppleEventDescriptor {
    guard let process = NSRunningApplication
      .runningApplications(withBundleIdentifier: Self.bundleIdentifier)
      .first(where: { application in !application.isTerminated })
      .flatMap({ application in
        NSAppleEventDescriptor(processIdentifier: application.processIdentifier).coerce(toDescriptorType: typeProcessSerialNumber)
      }) else {
      throw MusicIsClosed()
    }

    return process
  }

  func open() {
    NSWorkspace.shared.openApplication(at: Self.application, configuration: NSWorkspace.OpenConfiguration())
  }

  func revealAutomationPermission() {
    do {
      try Process.run(URL(fileURLWithPath: "/usr/bin/open"), arguments: [Self.automationSettings])
    } catch {
      // Nothing else can show the pane: the key keeps showing "no access".
    }
  }
}
