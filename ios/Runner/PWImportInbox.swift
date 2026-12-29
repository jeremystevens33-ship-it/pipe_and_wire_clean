import Foundation

/// The Share extension and Runner exchange only validated PW snapshots here.
enum PWImportInbox {
  static let groupIdentifier = "group.com.pipeandwireapp.pipeandwire.imports"
  static let maximumBytes = 1024 * 1024
  static let maximumPending = 8

  struct Attachment: Codable {
    let filename: String
    let contents: String
  }

  enum InboxError: LocalizedError {
    case unavailable, invalidFile, full

    var errorDescription: String? {
      switch self {
      case .unavailable: return "The Pipe & Wire import inbox is unavailable. Check App Groups signing on the iPhone build."
      case .invalidFile: return "Choose a valid Pipe & Wire project or update smaller than 1 MB."
      case .full: return "Open Pipe & Wire to review the pending files before importing more."
      }
    }
  }

  static func readFile(_ url: URL) throws -> Data {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    var coordinationError: NSError?
    var result: Result<Data, Error>?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readableURL in
      result = Result {
        let handle = try FileHandle(forReadingFrom: readableURL)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: maximumBytes + 1) ?? Data()
        guard !data.isEmpty, data.count <= maximumBytes else { throw InboxError.invalidFile }
        return data
      }
    }
    if let coordinationError = coordinationError { throw coordinationError }
    guard let result = result else { throw InboxError.invalidFile }
    return try result.get()
  }

  static func attachment(data: Data, filename: String?) throws -> Attachment {
    guard !data.isEmpty, data.count <= maximumBytes,
          let contents = String(data: data, encoding: .utf8),
          let parsed = try? JSONSerialization.jsonObject(with: data),
          let object = parsed as? [String: Any],
          object["format"] as? String == "pipe-and-wire",
          let kind = object["kind"] as? String,
          ["job_update", "report", "box_layout", "rack_project", "pipe_box_fill"].contains(kind)
    else { throw InboxError.invalidFile }
    let suggested = URL(fileURLWithPath: filename ?? "received.pw").lastPathComponent
    let name = suggested.lowercased().hasSuffix(".pw") ? suggested : "\(suggested).pw"
    return Attachment(filename: name, contents: contents)
  }

  private static func inboxDirectory() throws -> URL {
    guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier) else {
      throw InboxError.unavailable
    }
    return container.appendingPathComponent("PendingImports", isDirectory: true)
  }

  private static func entries(at directory: URL) throws -> [URL] {
    let manager = FileManager.default
    try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
    return try manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
      .filter { $0.pathExtension == "json" }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
  }

  static func enqueue(_ attachment: Attachment, directory: URL? = nil) throws {
    let directory = try directory ?? inboxDirectory()
    guard try entries(at: directory).count < maximumPending else { throw InboxError.full }
    let stamp = String(format: "%020lld", Int64(Date().timeIntervalSince1970 * 1_000_000))
    let url = directory.appendingPathComponent("\(stamp)-\(UUID().uuidString).json")
    try JSONEncoder().encode(attachment).write(to: url, options: .atomic)
  }

  static func dequeue(directory: URL? = nil) throws -> Attachment? {
    let directory = try directory ?? inboxDirectory()
    let manager = FileManager.default
    for url in try entries(at: directory) {
      let data = try Data(contentsOf: url)
      let decoded = try? JSONDecoder().decode(Attachment.self, from: data)
      let validated = decoded.flatMap { try? attachment(data: Data($0.contents.utf8), filename: $0.filename) }
      try manager.removeItem(at: url)
      if let validated = validated { return validated }
    }
    return nil
  }
}
