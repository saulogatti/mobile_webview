//
//  BaseCallbackResult.swift
//  shared-apple
//
//  Created by Lorenzo Pichilli on 17/10/22.
//

import Foundation

public class BaseCallbackResult<T> {
    public var error: (String, String?, Any?) -> Void = { _, _, _ in }
    public var nonNullSuccess: (T) -> Bool = { _ in true }
    public var nullSuccess: () -> Bool = { true }
    public var defaultBehaviour: (T?) -> Void = { _ in }

    func notImplemented() {
        defaultBehaviour(nil)
    }

    func resolve(_ result: T?) {
        let shouldRunDefaultBehaviour = result.map(nonNullSuccess) ?? nullSuccess()
        if shouldRunDefaultBehaviour {
            defaultBehaviour(result)
        }
    }
}
