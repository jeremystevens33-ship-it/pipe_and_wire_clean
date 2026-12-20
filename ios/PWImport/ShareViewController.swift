import UIKit
import UniformTypeIdentifiers

/// Receives an attachment from the system Share sheet. The main app performs
/// its normal import preview when it next becomes active.
final class ShareViewController: UIViewController {
  private let message = UILabel()
  private let spinner = UIActivityIndicatorView(style: .large)
  private let done = UIButton(type: .system)
  private var started = false

  override func loadView() {
    let container = UIView()
    container.backgroundColor = .systemBackground
    let title = UILabel()
    title.text = "Pipe & Wire"
    title.font = .preferredFont(forTextStyle: .title2)
    title.textAlignment = .center
    message.font = .preferredFont(forTextStyle: .body)
    message.adjustsFontForContentSizeCategory = true
    message.textAlignment = .center
    message.numberOfLines = 0
    message.text = "Preparing the received file…"
    done.setTitle("Done", for: .normal)
    done.isEnabled = false
    done.addTarget(self, action: #selector(finish), for: .touchUpInside)
    let stack = UIStackView(arrangedSubviews: [title, spinner, message, done])
    stack.axis = .vertical
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: container.layoutMarginsGuide.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: container.layoutMarginsGuide.trailingAnchor),
      stack.centerYAnchor.constraint(equalTo: container.safeAreaLayoutGuide.centerYAnchor),
      done.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
    ])
    view = container
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !started else { return }
    started = true
    spinner.startAnimating()
    let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
      .flatMap { $0.attachments ?? [] }
    guard providers.count == 1, let provider = providers.first else {
      showResult(.failure(PWImportInbox.InboxError.invalidFile)); return
    }
    let preferred = ["com.pipeandwire.project", UTType.fileURL.identifier, UTType.json.identifier,
                     UTType.plainText.identifier, UTType.utf8PlainText.identifier, UTType.text.identifier,
                     UTType.data.identifier, UTType.item.identifier]
    var types = preferred.filter { provider.hasItemConformingToTypeIdentifier($0) }
    let additionalTypes = provider.registeredTypeIdentifiers.filter { $0.hasPrefix("dyn.") && !types.contains($0) }
    types.append(contentsOf: additionalTypes)
    read(provider, types: types, index: 0)
  }

  private func read(_ provider: NSItemProvider, types: [String], index: Int) {
    guard index < types.count else {
      showResult(.failure(PWImportInbox.InboxError.invalidFile)); return
    }
    let type = types[index]
    let next: () -> Void = { [weak self] in
      self?.read(provider, types: types, index: index + 1)
    }
    // File URLs are supplied as objects, while generic document and text
    // providers can offer a temporary file or an in-memory representation.
    if type == UTType.fileURL.identifier {
      loadItem(provider, type: type, next: next)
      return
    }
    provider.loadFileRepresentation(forTypeIdentifier: type) { [weak self] url, _ in
      guard let self = self else { return }
      if let url = url, let data = try? PWImportInbox.readFile(url),
         let attachment = try? PWImportInbox.attachment(data: data, filename: provider.suggestedName ?? url.lastPathComponent) {
        self.save(attachment)
      } else {
        self.loadItem(provider, type: type, next: next)
      }
    }
  }

  private func loadItem(_ provider: NSItemProvider, type: String, next: @escaping () -> Void) {
    provider.loadItem(forTypeIdentifier: type, options: nil) { [weak self] item, _ in
      guard let self = self else { return }
      let data: Data?
      var name = provider.suggestedName
      if let url = item as? URL, url.isFileURL {
        data = try? PWImportInbox.readFile(url)
        name = name ?? url.lastPathComponent
      } else if let bytes = item as? Data {
        data = bytes
      } else if let text = item as? String, text.utf8.count <= PWImportInbox.maximumBytes {
        data = Data(text.utf8)
      } else {
        data = nil
      }
      if let data = data, let attachment = try? PWImportInbox.attachment(data: data, filename: name) {
        self.save(attachment)
      } else {
        next()
      }
    }
  }

  private func save(_ attachment: PWImportInbox.Attachment) {
    do {
      try PWImportInbox.enqueue(attachment)
      showResult(.success(attachment))
    } catch {
      showResult(.failure(error))
    }
  }

  private func showResult(_ result: Result<PWImportInbox.Attachment, Error>) {
    DispatchQueue.main.async {
      self.spinner.stopAnimating()
      switch result {
      case .success(let attachment):
        self.message.text = "\(attachment.filename) is ready. Tap Done, then open Pipe & Wire to review it."
      case .failure(let error):
        self.message.text = error.localizedDescription
      }
      self.done.isEnabled = true
    }
  }

  @objc private func finish() {
    extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
  }
}
