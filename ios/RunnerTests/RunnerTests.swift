import Flutter
import UIKit
import XCTest
import UniformTypeIdentifiers
@testable import Runner

class RunnerTests: XCTestCase {

  func testPWDocumentIsRegisteredForOpeningAsContent() throws {
    let type = try XCTUnwrap(UTType(filenameExtension: "pw"))
    XCTAssertEqual(type.identifier, PWProjectDocument.typeIdentifier)
    XCTAssertTrue(type.conforms(to: .data))
    XCTAssertTrue(type.conforms(to: .content))
    XCTAssertFalse(type.conforms(to: .json))
    let info = try XCTUnwrap(Bundle(for: AppDelegate.self).infoDictionary)
    XCTAssertEqual(info["LSSupportsOpeningDocumentsInPlace"] as? Bool, true)
    let documents = try XCTUnwrap(info["CFBundleDocumentTypes"] as? [[String: Any]])
    XCTAssertTrue(documents.contains {
      ($0["LSItemContentTypes"] as? [String])?.contains(type.identifier) == true &&
      $0["CFBundleTypeRole"] as? String == "Editor"
    })
  }

  func testCoordinatedImportReadsSnapshotWithoutModifyingOriginal() throws {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory,
      withIntermediateDirectories: true, attributes: nil)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("box-layout 2.pw")
    let original = Data("{\"name\":\"Rack ½\"}".utf8)
    try original.write(to: file)
    XCTAssertEqual(try PWProjectDocument.readContents(from: file), String(data: original, encoding: .utf8))
    XCTAssertEqual(try Data(contentsOf: file), original)
    try Data(repeating: 65, count: 1024 * 1024 + 1).write(to: file)
    XCTAssertThrowsError(try PWProjectDocument.readContents(from: file))
    try Data([0xFF, 0xFE]).write(to: file)
    XCTAssertThrowsError(try PWProjectDocument.readContents(from: file))
  }

  func testMailCanLoadNamedPWAttachmentThroughEitherRepresentation() throws {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory,
      withIntermediateDirectories: true, attributes: nil)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("Box-Layout.pw")
    let contents = Data("{\"format\":\"pipe-and-wire\",\"kind\":\"box_layout\"}".utf8)
    try contents.write(to: file)
    let provider = PWProjectDocument.shareProvider(for: file)
    XCTAssertEqual(provider.suggestedName, "Box-Layout.pw")
    var loads: [XCTestExpectation] = []
    for identifier in [PWProjectDocument.typeIdentifier, "public.data"] {
      XCTAssertTrue(provider.hasItemConformingToTypeIdentifier(identifier))
      let loaded = expectation(description: "Load file as \(identifier)")
      loads.append(loaded)
      provider.loadFileRepresentation(forTypeIdentifier: identifier) { url, error in
        defer { loaded.fulfill() }
        XCTAssertNil(error)
        guard let url = url else { XCTFail("Missing file representation"); return }
        XCTAssertEqual(try? Data(contentsOf: url), contents)
      }
    }
    wait(for: loads, timeout: 5)
  }

}
