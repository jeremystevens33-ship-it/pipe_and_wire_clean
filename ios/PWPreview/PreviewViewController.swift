import QuickLook
import UIKit

final class PreviewViewController: UIViewController, QLPreviewingController {
  private let titleLabel = UILabel()
  private let filenameLabel = UILabel()

  override func loadView() {
    let container = UIView()
    container.backgroundColor = .systemBackground

    titleLabel.font = .preferredFont(forTextStyle: .title1)
    filenameLabel.font = .preferredFont(forTextStyle: .body)
    filenameLabel.textColor = .secondaryLabel
    for label in [titleLabel, filenameLabel] {
      label.adjustsFontForContentSizeCategory = true
      label.numberOfLines = 0
    }

    let stack = UIStackView(arrangedSubviews: [titleLabel, filenameLabel])
    stack.axis = .vertical
    stack.spacing = 8
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor, constant: 24),
      stack.leadingAnchor.constraint(equalTo: container.layoutMarginsGuide.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: container.layoutMarginsGuide.trailingAnchor),
    ])
    view = container
  }

  func preparePreviewOfFile(at url: URL, completionHandler: @escaping (Error?) -> Void) {
    do {
      let handle = try FileHandle(forReadingFrom: url)
      defer { try? handle.close() }
      let limit = 1024 * 1024
      let data = try handle.read(upToCount: limit + 1) ?? Data()
      guard data.count <= limit,
            let document = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            document["format"] as? String == "pipe-and-wire" else {
        throw CocoaError(.fileReadCorruptFile)
      }

      let projectType: String
      switch document["kind"] as? String {
      case "box_layout": projectType = "Box Layout"
      case "rack_project": projectType = "Rack Project"
      default: projectType = "Pipe & Wire Project"
      }

      DispatchQueue.main.async {
        self.loadViewIfNeeded()
        self.titleLabel.text = projectType
        self.filenameLabel.text = url.lastPathComponent
        completionHandler(nil)
      }
    } catch {
      completionHandler(error)
    }
  }
}
