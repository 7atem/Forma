import XCTest
@testable import FormaCore

final class ApplePortableBackupTests: XCTestCase {
    func testEncryptDecryptRoundTripAndTamperRejection() throws {
        let payload = Data("{\"workouts\":[],\"meals\":[]}".utf8)
        let password = "correct-horse-battery"
        let archive = try ApplePortableBackup.encrypt(plaintext: payload, password: password)

        XCTAssertEqual(archive.prefix(8), Data("FORMAIB1".utf8))
        let decrypted = try ApplePortableBackup.decrypt(archive: archive, password: password)
        XCTAssertEqual(decrypted, payload)

        // Wrong password must fail authentication.
        XCTAssertThrowsError(try ApplePortableBackup.decrypt(archive: archive, password: "wrong-password-123")) { error in
            XCTAssertEqual(error as? ApplePortableBackupError, .authenticationFailed)
        }

        // Tampered ciphertext byte must fail authentication.
        var tamperedBody = archive
        tamperedBody[tamperedBody.count - 1] ^= 0xFF
        XCTAssertThrowsError(try ApplePortableBackup.decrypt(archive: tamperedBody, password: password)) { error in
            XCTAssertEqual(error as? ApplePortableBackupError, .authenticationFailed)
        }

        // Tampered header/AAD salt byte must fail authentication.
        var tamperedHeader = archive
        tamperedHeader[15] ^= 0x01
        XCTAssertThrowsError(try ApplePortableBackup.decrypt(archive: tamperedHeader, password: password)) { error in
            XCTAssertEqual(error as? ApplePortableBackupError, .authenticationFailed)
        }
    }

    func testRejectsShortPasswordAndAndroidMagic() {
        let payload = Data("{}".utf8)
        XCTAssertThrowsError(try ApplePortableBackup.encrypt(plaintext: payload, password: "short")) { error in
            XCTAssertEqual(error as? ApplePortableBackupError, .invalidPasswordLength)
        }
        let androidHeader = Data("FORMABK1".utf8) + Data(repeating: 0, count: 60)
        XCTAssertThrowsError(try ApplePortableBackup.decrypt(archive: androidHeader, password: "valid-password-123")) { error in
            XCTAssertEqual(error as? ApplePortableBackupError, .invalidArchiveFormat)
        }
    }
}
