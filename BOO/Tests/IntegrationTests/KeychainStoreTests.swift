import XCTest
@testable import BOO

final class KeychainStoreTests: XCTestCase {
    func testWriteReadDelete() throws {
        let store = KeychainStore(service: "app.boo.companion.tests.\(UUID().uuidString)")
        let account = "test.\(UUID().uuidString)"
        try store.set("secret-value", account: account)
        XCTAssertEqual(try store.get(account: account), "secret-value")
        try store.delete(account: account)
        XCTAssertNil(store.getOptional(account: account))
    }
}
