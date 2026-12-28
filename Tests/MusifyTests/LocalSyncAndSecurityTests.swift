import XCTest
@testable import MusifyCore

final class LocalSyncAndSecurityTests: XCTestCase {
    func testAESGCMRoundTrip() throws {
        let keyHex = String(repeating: "ab", count: 32) // 32 bytes = 256-bit
        let plaintext = Data("Musify sync payload".utf8)
        let encrypted = try LocalSyncService.encryptPayload(plaintext, keyHex: keyHex)
        XCTAssertNotEqual(encrypted, plaintext)

        let decrypted = try LocalSyncService.decryptPayload(encrypted, keyHex: keyHex)
        XCTAssertEqual(decrypted, plaintext)
    }

    func testCRDTMergeLamportClockAndTieBreaking() {
        let local = SyncDocument(cells: [
            "fav:1": SyncCell(valueJson: "old", clock: 5, device: "mac-a"),
            "fav:2": SyncCell(valueJson: "tie-b", clock: 10, device: "mac-b")
        ])
        let remote = SyncDocument(cells: [
            "fav:1": SyncCell(valueJson: "new", clock: 6, device: "mac-b"),
            "fav:2": SyncCell(valueJson: "tie-a", clock: 10, device: "mac-a"),
            "fav:3": SyncCell(valueJson: "added", clock: 1, device: "mac-b")
        ])
        let merged = LocalSyncService.mergeDocuments(local: local, remote: remote)
        XCTAssertEqual(merged.cells["fav:1"]?.valueJson, "new")
        XCTAssertEqual(merged.cells["fav:2"]?.valueJson, "tie-b") // mac-b > mac-a
        XCTAssertEqual(merged.cells["fav:3"]?.valueJson, "added")
    }

    func testPublicIPv4Filter() {
        XCTAssertFalse(ProxyService.isPublicIPv4("127.0.0.1"))
        XCTAssertFalse(ProxyService.isPublicIPv4("10.0.0.1"))
        XCTAssertFalse(ProxyService.isPublicIPv4("192.168.1.1"))
        XCTAssertFalse(ProxyService.isPublicIPv4("172.16.0.1"))
        XCTAssertFalse(ProxyService.isPublicIPv4("100.64.0.1"))
        XCTAssertFalse(ProxyService.isPublicIPv4("169.254.1.1"))
        XCTAssertTrue(ProxyService.isPublicIPv4("8.8.8.8"))
    }
}
