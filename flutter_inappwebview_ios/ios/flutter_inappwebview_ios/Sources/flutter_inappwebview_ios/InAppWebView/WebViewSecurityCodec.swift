import Flutter
import Foundation
import WebKit

extension PermissionRequest {
    var pigeonValue: WebViewPermissionRequest? {
        let typedResources = resources.compactMap { resource -> WebViewPermissionResource? in
            if resource as? String == "deviceOrientationAndMotion" {
                return .deviceOrientationAndMotion
            }
            guard let rawValue = resource as? Int, let captureType = WKMediaCaptureType(rawValue: rawValue) else {
                return nil
            }
            switch captureType {
            case .camera: return .camera
            case .microphone: return .microphone
            case .cameraAndMicrophone: return .cameraAndMicrophone
            @unknown default: return nil
            }
        }
        // Never request a grant for only a subset of a permission group.
        guard typedResources.count == resources.count else { return nil }
        return WebViewPermissionRequest(origin: origin, resources: typedResources, frame: frame.pigeonValue)
    }
}

extension HttpAuthenticationChallenge {
    var pigeonValue: WebViewAuthenticationChallenge {
        WebViewAuthenticationChallenge(
            protectionSpace: protectionSpace,
            previousFailureCount: previousFailureCount,
            failureResponse: failureResponse,
            error: error,
            proposedCredential: proposedCredential
        )
    }
}

extension URLAuthenticationChallenge {
    var pigeonValue: WebViewAuthenticationChallenge {
        WebViewAuthenticationChallenge(
            protectionSpace: protectionSpace,
            previousFailureCount: previousFailureCount,
            failureResponse: failureResponse,
            error: error,
            proposedCredential: proposedCredential
        )
    }
}

private extension WebViewAuthenticationChallenge {
    init(
        protectionSpace: URLProtectionSpace,
        previousFailureCount: Int,
        failureResponse: URLResponse?,
        error: Error?,
        proposedCredential: URLCredential?
    ) {
        self.init(
            protectionSpace: protectionSpace.pigeonValue,
            previousFailureCount: Int64(previousFailureCount),
            failureResponse: failureResponse?.pigeonAuthFailureResponse,
            error: error?.localizedDescription,
            proposedCredential: proposedCredential?.pigeonValue
        )
    }
}

extension URLProtectionSpace {
    var pigeonValue: WebViewProtectionSpace {
        let error = sslError
        return WebViewProtectionSpace(
            host: host,
            port: Int64(port),
            authenticationMethod: authenticationMethod,
            receivesCredentialSecurely: receivesCredentialSecurely,
            protocolName: self.protocol,
            realm: realm,
            proxyType: proxyType,
            distinguishedNames: distinguishedNames?.map(FlutterStandardTypedData.init(bytes:)),
            certificate: x509Certificate.map(FlutterStandardTypedData.init(bytes:)),
            sslErrorCode: error?.errorType.map { Int64($0.rawValue) },
            sslErrorMessage: error?.message
        )
    }
}

private extension URLResponse {
    var pigeonAuthFailureResponse: WebViewAuthFailureResponse {
        let http = self as? HTTPURLResponse
        return WebViewAuthFailureResponse(
            expectedContentLength: expectedContentLength,
            mimeType: mimeType,
            suggestedFilename: suggestedFilename,
            textEncodingName: textEncodingName,
            url: url?.absoluteString,
            headers: pigeonHeaders(http?.allHeaderFields),
            statusCode: http.map { Int64($0.statusCode) }
        )
    }
}

extension URLCredential {
    var pigeonValue: WebViewAuthCredential {
        let certificateBytes = (certificates as? [SecCertificate])?.map { FlutterStandardTypedData(bytes: $0.data) } ?? []
        return WebViewAuthCredential(
            certificates: certificateBytes,
            persistence: Int64(persistence.rawValue),
            username: user,
            password: password
        )
    }
}

extension WebViewHttpAuthResponse {
    var nativeValue: HttpAuthResponse {
        HttpAuthResponse(
            username: username,
            password: password,
            permanentPersistence: permanentPersistence,
            action: action.map(Int.init)
        )
    }
}

extension WebViewClientCertResponse {
    var nativeValue: ClientCertResponse {
        ClientCertResponse(
            certificatePath: certificatePath,
            certificatePassword: certificatePassword,
            keyStoreType: keyStoreType,
            action: action.map(Int.init)
        )
    }
}
