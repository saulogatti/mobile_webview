import CoreFoundation
import Foundation

extension HitTestResult {
    var pigeonValue: WebViewHitTestResult {
        WebViewHitTestResult(type: Int64(type.rawValue), extra: extra)
    }
}

func encodeContextMenuItemId(_ id: Any) -> (value: WebViewContextMenuItemId, selectorSuffix: String)? {
    if let id = id as? String {
        let selectorValue = Data(id.utf8).base64EncodedString()
        return (WebViewContextMenuStringId(value: id), "string-\(selectorValue)")
    }
    guard let number = id as? NSNumber,
          CFGetTypeID(number) != CFBooleanGetTypeID(),
          !["f", "d"].contains(String(cString: number.objCType)),
          let integer = number as? Int64 else {
        return nil
    }
    return (WebViewContextMenuIntegerId(value: integer), "integer-\(integer)")
}

extension CreateWindowAction {
    var pigeonValue: WebViewNewWindowRequest {
        WebViewNewWindowRequest(
            action: navigationAction.pigeonValue,
            windowId: windowId,
            features: WebViewWindowFeatures(
                allowsResizing: windowFeatures.allowsResizing?.boolValue,
                height: windowFeatures.height?.doubleValue,
                menuBarVisibility: windowFeatures.menuBarVisibility?.boolValue,
                statusBarVisibility: windowFeatures.statusBarVisibility?.boolValue,
                toolbarsVisibility: windowFeatures.toolbarsVisibility?.boolValue,
                width: windowFeatures.width?.doubleValue,
                x: windowFeatures.x?.doubleValue,
                y: windowFeatures.y?.doubleValue
            ),
            isDialog: isDialog
        )
    }
}

extension DownloadStartRequest {
    var pigeonValue: WebViewDownloadRequest {
        WebViewDownloadRequest(
            url: url,
            contentLength: contentLength,
            userAgent: userAgent,
            contentDisposition: contentDisposition,
            mimeType: mimeType,
            suggestedFilename: suggestedFilename,
            textEncodingName: textEncodingName
        )
    }
}

extension WebViewCustomSchemeResponse {
    var nativeValue: CustomSchemeResponse {
        CustomSchemeResponse(data: data.data, contentType: contentType, contentEncoding: contentEncoding)
    }
}

extension WebViewJavaScriptDialogResponse {
    var alertResponse: JsAlertResponse {
        JsAlertResponse(
            message: message,
            confirmButtonTitle: confirmButtonTitle,
            handledByClient: handledByClient,
            action: action.map(Int.init)
        )
    }

    var confirmResponse: JsConfirmResponse {
        JsConfirmResponse(
            message: message,
            confirmButtonTitle: confirmButtonTitle,
            cancelButtonTitle: cancelButtonTitle ?? "",
            handledByClient: handledByClient,
            action: action.map(Int.init)
        )
    }

    var promptResponse: JsPromptResponse {
        JsPromptResponse(
            message: message,
            defaultValue: defaultValue ?? "",
            confirmButtonTitle: confirmButtonTitle,
            cancelButtonTitle: cancelButtonTitle ?? "",
            handledByClient: handledByClient,
            value: value,
            action: action.map(Int.init)
        )
    }
}
