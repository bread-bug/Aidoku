//
//  SchemaSetup.swift
//  Aidoku (iOS)
//
//  One-time build: creates every CloudKit record type and field of the data model in the
//  development environment. It never opens the library and never starts the normal sync.
//

import CloudKit
import CoreData
import UIKit

@main
final class SchemaAppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }
}

final class SchemaViewController: UIViewController {
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let button = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        titleLabel.font = .preferredFont(forTextStyle: .title2)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        detailLabel.font = .preferredFont(forTextStyle: .body)
        detailLabel.textColor = .secondaryLabel
        detailLabel.textAlignment = .center
        detailLabel.numberOfLines = 0
        button.setTitle("Create iCloud Fields", for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.addTarget(self, action: #selector(start), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, detailLabel, spinner, button])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 80),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -40),
            stack.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -28)
        ])

        show("iCloud Setup", "Creates every iCloud field Aidoku can use. Your library stays closed and isn't changed.", busy: false)
    }

    private func show(_ title: String, _ detail: String, busy: Bool, again: Bool = true) {
        titleLabel.text = title
        detailLabel.text = detail
        button.isHidden = busy || !again
        if busy { spinner.startAnimating() } else { spinner.stopAnimating() }
        UIApplication.shared.isIdleTimerDisabled = busy
        UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
    }

    @objc private func start() {
        show("Creating Fields…", "This can take a few minutes. Keep the app open.", busy: true)
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try SchemaSetup.run() }
            DispatchQueue.main.async { [weak self] in
                switch result {
                    case .success(let types):
                        self?.show(
                            "Done",
                            "Created or checked in Development:\n\n\(types.joined(separator: "\n"))\n\n"
                                + "Now press Deploy Schema Changes in the dashboard, then install the normal Aidoku over this.",
                            busy: false,
                            again: false
                        )
                    case .failure(let error):
                        let error = error as NSError
                        self?.show("Not Finished", "\(error.localizedDescription)\n\n\(error.domain) \(error.code)\n\(error.userInfo)", busy: false)
                }
            }
        }
    }
}

enum SchemaSetup {
    private struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }

    /// Returns the record types of the model, with their number of fields.
    static func run() throws -> [String] {
        guard let containerID = Bundle.main.infoDictionary?["ICLOUD_CONTAINER_ID"] as? String else {
            throw Failure("This build names no iCloud container.")
        }
        guard FileManager.default.ubiquityIdentityToken != nil else {
            throw Failure("iCloud isn't available. Check that you are signed in to iCloud on this device.")
        }
        guard
            let modelURL = Bundle.main.url(forResource: "Aidoku", withExtension: "momd"),
            let model = NSManagedObjectModel(contentsOf: modelURL),
            let entities = model.entities(forConfigurationName: "Cloud"), !entities.isEmpty
        else {
            throw Failure("Aidoku's data model wasn't found.")
        }

        // An empty store of its own in the temporary folder: the library's is never opened.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("schema-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let description = NSPersistentStoreDescription(url: folder.appendingPathComponent("Schema.sqlite"))
        description.configuration = "Cloud"
        description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: containerID)

        let container = NSPersistentCloudKitContainer(name: "Aidoku", managedObjectModel: model)
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError { throw loadError }

        try container.initializeCloudKitSchema(options: [])

        return entities
            .map { "\($0.name ?? "?"): \($0.properties.count) fields" }
            .sorted()
    }
}
