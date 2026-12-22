import Foundation
import CryptoKit
import CommonCrypto
import Security

public enum ApplePortableBackupError: Error, Equatable {
    case invalidPasswordLength
    case payloadTooLarge
    case invalidArchiveFormat
    case unsupportedParameters
    case authenticationFailed
    case nestingTooDeep
    case randomFailure
    case keyDerivationFailed
}

/// Authenticated password-encrypted portable archive for iPhone `SavedState` JSON (`FORMAIB1`).
/// Uses PBKDF2-HMAC-SHA256 (600,000 iterations) + AES-256-GCM with the 40-byte header as AAD.
/// Separate magic (`FORMAIB1`) prevents cross-schema confusion with Android's `FORMABK1`.
public enum ApplePortableBackup {
    public static let magic = Data("FORMAIB1".utf8)
    public static let iterations: UInt32 = 600_000
    public static let maxPlaintextBytes = 16 * 1024 * 1024
    public static let headerBytes = 40 // 8 magic + 4 iterations + 16 salt + 12 nonce
    public static let tagBytes = 16
    public static let minPasswordBytes = 12
    public static let maxPasswordBytes = 1024

    public static func encrypt(plaintext: Data, password: String) throws -> Data {
        let passwordBytes = Data(password.utf8)
        guard (minPasswordBytes...maxPasswordBytes).contains(passwordBytes.count) else {
            throw ApplePortableBackupError.invalidPasswordLength
        }
        guard plaintext.count <= maxPlaintextBytes else {
            throw ApplePortableBackupError.payloadTooLarge
        }
        let salt = try randomBytes(count: 16)
        let nonceBytes = try randomBytes(count: 12)
        var header = Data(capacity: headerBytes)
        header.append(magic)
        var bigEndianIter = iterations.bigEndian
        header.append(Data(bytes: &bigEndianIter, count: 4))
        header.append(salt)
        header.append(nonceBytes)

        let key = try deriveKey(password: passwordBytes, salt: salt, iterations: iterations)
        let nonce = try AES.GCM.Nonce(data: nonceBytes)
        let sealed = try AES.GCM.seal(plaintext, using: key, nonce: nonce, authenticating: header)
        var out = Data(capacity: headerBytes + sealed.ciphertext.count + tagBytes)
        out.append(header)
        out.append(sealed.ciphertext)
        out.append(sealed.tag)
        return out
    }

    public static func decrypt(archive: Data, password: String) throws -> Data {
        let passwordBytes = Data(password.utf8)
        guard (minPasswordBytes...maxPasswordBytes).contains(passwordBytes.count) else {
            throw ApplePortableBackupError.invalidPasswordLength
        }
        let minSize = headerBytes + tagBytes
        let maxSize = maxPlaintextBytes + headerBytes + tagBytes
        guard (minSize...maxSize).contains(archive.count) else {
            throw ApplePortableBackupError.invalidArchiveFormat
        }
        let header = archive.prefix(headerBytes)
        guard header.prefix(8) == magic else {
            throw ApplePortableBackupError.invalidArchiveFormat
        }
        let iterSlice = header.dropFirst(8).prefix(4)
        let storedIterations = iterSlice.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        guard storedIterations == iterations else {
            throw ApplePortableBackupError.unsupportedParameters
        }
        let salt = Data(header.dropFirst(12).prefix(16))
        let nonceBytes = Data(header.dropFirst(28).prefix(12))
        let body = archive.dropFirst(headerBytes)
        let ciphertext = body.dropLast(tagBytes)
        let tag = body.suffix(tagBytes)

        let key = try deriveKey(password: passwordBytes, salt: salt, iterations: storedIterations)
        let nonce = try AES.GCM.Nonce(data: nonceBytes)
        let box = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)
        let plaintext: Data
        do {
            plaintext = try AES.GCM.open(box, using: key, authenticating: header)
        } catch {
            throw ApplePortableBackupError.authenticationFailed
        }
        if let text = String(data: plaintext, encoding: .utf8) {
            try checkJsonDepth(text)
        }
        return plaintext
    }

    private static func randomBytes(count: Int) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        guard status == errSecSuccess else { throw ApplePortableBackupError.randomFailure }
        return Data(bytes)
    }

    private static func deriveKey(password: Data, salt: Data, iterations: UInt32) throws -> SymmetricKey {
        var derived = [UInt8](repeating: 0, count: 32)
        let status: CCCryptorStatus = password.withUnsafeBytes { passBuf in
            salt.withUnsafeBytes { saltBuf in
                guard let passPtr = passBuf.bindMemory(to: Int8.self).baseAddress,
                      let saltPtr = saltBuf.bindMemory(to: UInt8.self).baseAddress else {
                    return CCCryptorStatus(kCCParamError)
                }
                return CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    passPtr, password.count,
                    saltPtr, salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    iterations,
                    &derived, derived.count
                )
            }
        }
        guard status == CCCryptorStatus(kCCSuccess) else { throw ApplePortableBackupError.keyDerivationFailed }
        defer { for i in derived.indices { derived[i] = 0 } }
        return SymmetricKey(data: derived)
    }

    private static func checkJsonDepth(_ text: String) throws {
        var quoted = false
        var escaped = false
        var depth = 0
        for ch in text {
            if quoted {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    quoted = false
                }
            } else {
                switch ch {
                case "\"": quoted = true
                case "{", "[":
                    depth += 1
                    if depth > 32 { throw ApplePortableBackupError.nestingTooDeep }
                case "}", "]":
                    depth -= 1
                default: break
                }
            }
        }
    }
}
