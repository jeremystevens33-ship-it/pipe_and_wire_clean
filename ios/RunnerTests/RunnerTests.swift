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
