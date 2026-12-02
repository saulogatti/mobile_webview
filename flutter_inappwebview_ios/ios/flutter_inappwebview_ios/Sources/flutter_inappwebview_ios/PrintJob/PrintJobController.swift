//
//  PrintJob.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 09/05/22.
//

import Foundation
import UIKit
import Flutter

public enum PrintJobState: Int {
    case created = 1
    case started = 3
    case completed = 5
    case failed = 6
    case canceled = 7
}

public class PrintJobController: NSObject, Disposable, UIPrintInteractionControllerDelegate {
    static let METHOD_CHANNEL_NAME_PREFIX = "com.pichillilorenzo/flutter_inappwebview_printjobcontroller_"
    var id: String
    var plugin: InAppWebViewFlutterPlugin?
    var job: UIPrintInteractionController?
    var settings: PrintJobSettings?
    var printFormatter: UIPrintFormatter?
    var printPageRenderer: UIPrintPageRenderer?
    private var channelDelegate: PrintJobChannelDelegate?
    var state = PrintJobState.created
    var creationTime = Int64(Date().timeIntervalSince1970 * 1000)
    
    public convenience init(plugin: InAppWebViewFlutterPlugin, id: String, job: UIPrintInteractionController? = nil, settings: PrintJobSettings? = nil) {
        self.init(messenger: plugin.registrar.messenger(), id: id, job: job, settings: settings)
        self.plugin = plugin
    }

    init(messenger: FlutterBinaryMessenger, id: String, job: UIPrintInteractionController? = nil, settings: PrintJobSettings? = nil) {
        self.id = id
        self.job = job
        self.settings = settings
        self.printFormatter = job?.printFormatter
        self.printPageRenderer = job?.printPageRenderer
        super.init()
        job?.delegate = self
        channelDelegate = PrintJobChannelDelegate(
            controller: self,
            messenger: messenger,
            suffix: Self.METHOD_CHANNEL_NAME_PREFIX + id
        )
    }

    public func printInteractionControllerWillStartJob(_ printInteractionController: UIPrintInteractionController) {
        state = .started
    }
    
    public func present(animated: Bool, completionHandler: UIPrintInteractionController.CompletionHandler? = nil) {
        guard let job = job else {
            return
        }
        
        job.present(animated: animated, completionHandler: { [weak self] (printController, completed, error) in
            if !completed {
                if let _ = error {
                    self?.state = .failed
                } else {
                    self?.state = .canceled
                }
            } else {
                self?.state = .completed
            }
            self?.channelDelegate?.onComplete(completed: completed, error: error)
            if let completionHandler = completionHandler {
                completionHandler(printController, completed, error)
            }
        })
    }
    
    public func getInfo() -> PrintJobInfo? {
        guard let _ = job else {
            return nil
        }
        
        return PrintJobInfo.init(fromPrintJobController: self)
    }
    
    func dismiss(animated: Bool) {
        guard let job = job, job.delegate === self else { return }
        job.dismiss(animated: animated)
    }

    public func disposeNoDismiss() {
        release(dismiss: false)
    }

    public func dispose() {
        release(dismiss: true)
    }

    private func release(dismiss: Bool) {
        channelDelegate?.unregister()
        channelDelegate = nil
        printFormatter = nil
        printPageRenderer = nil
        if let job = job, job.delegate === self {
            job.delegate = nil
            if dismiss {
                job.dismiss(animated: false)
            }
        }
        job = nil
        plugin?.printJobManager?.jobs[id] = nil
        plugin = nil
    }

    deinit {
        channelDelegate?.unregister()
        debugPrint("PrintJobController - dealloc")
    }
}
