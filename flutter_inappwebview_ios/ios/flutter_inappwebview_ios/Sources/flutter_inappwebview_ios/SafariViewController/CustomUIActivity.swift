//
//  CustomUIActivity.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 08/05/22.
//

import UIKit

final class CustomUIActivity: UIActivity {
    private let label: String
    private let image: UIImage?
    private let onPerform: () -> Void

    init(label: String, image: UIImage?, onPerform: @escaping () -> Void) {
        self.label = label
        self.image = image
        self.onPerform = onPerform
    }

    override class var activityCategory: UIActivity.Category { .action }
    override var activityTitle: String? { label }
    override var activityImage: UIImage? { image }

    override func canPerform(withActivityItems activityItems: [Any]) -> Bool { true }

    override func perform() {
        onPerform()
        activityDidFinish(true)
    }
}
