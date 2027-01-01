import Darwin
import Foundation

/// Keep this instance alive for the entire editing session. The lock is on a
/// stable sibling because each atomic save replaces the village file's inode.
public final class VillageStore {
  public enum Failure: LocalizedError {
    case busy, conflict, unreadable, notLoaded

    public var errorDescription: String? {
      switch self {
      case .busy:
        return "Another copy of Terrarium has this village open. Quit that copy before reopening."
      case .conflict:
        return
          "The village changed on disk. Terrarium left those changes intact. Reopen the village to load them."
      case .unreadable:
        return
          "Terrarium could not read this village. The save and its previous copy are untouched."
      case .notLoaded:
        return "Open the village successfully before saving."
      }
    }
  }

  private let url: URL
  private let previous: URL
  private let descriptor: Int32
  private var loaded = false
  private var baseline: Data?

  public init(url: URL) throws {
    self.url = url
    let stem = url.deletingPathExtension()
    previous = stem.appendingPathExtension("previous.json")
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    // O_EXLOCK takes the advisory lock as part of open. Never unlink the
    // lockfile, even on exit. Closing the descriptor releases the lock.
    let flags = O_RDWR | O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW
    let fd = Darwin.open(stem.appendingPathExtension("lock").path, flags, 0o600)
    guard fd >= 0 else {
      let code = errno
      if code == EWOULDBLOCK { throw Failure.busy }
      throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
    }
    descriptor = fd
  }

  deinit { Darwin.close(descriptor) }

  private func read() throws -> Data? {
    do {
      return try Data(contentsOf: url)
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
      return nil
    } catch {
      throw Failure.unreadable
    }
  }

  public func load() throws -> World? {
    loaded = false
    let data = try read()
    let village: World?
    do { village = try data.map { try JSONDecoder().decode(World.self, from: $0) } } catch {
      throw Failure.unreadable
    }
    baseline = data
    loaded = true
    return village
  }

  public func save(_ world: World) throws {
    guard loaded else { throw Failure.notLoaded }
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let next = try encoder.encode(world)
    // Older versions do not participate in the lock. Check the exact bytes
    // before rotating the last known good save and again before replacement.
    guard try read() == baseline else { throw Failure.conflict }
    if let baseline {
      guard next != baseline else { return }
      try baseline.write(to: previous, options: .atomic)
      guard try read() == baseline else { throw Failure.conflict }
    }
    try next.write(to: url, options: .atomic)
    baseline = next
  }
}
