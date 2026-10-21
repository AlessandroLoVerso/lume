import Foundation

// Mini-harness: niente XCTest, così i test girano con un solo swiftc sul Mac.

var testCount = 0
var testFailures = 0

struct TestFailure: Error, CustomStringConvertible {
    let description: String
}

func test(_ name: String, _ body: () throws -> Void) {
    testCount += 1
    do {
        try body()
        print("ok  ", name)
    } catch {
        testFailures += 1
        print("FAIL", name, "\n     ", error)
    }
}

func expect(_ condition: Bool, _ message: @autoclosure () -> String = "",
            file: StaticString = #fileID, line: UInt = #line) throws {
    if !condition { throw TestFailure(description: "\(file):\(line) \(message())") }
}

func expectEqual<T: Equatable>(_ actual: T, _ expected: T,
                               file: StaticString = #fileID, line: UInt = #line) throws {
    if actual != expected {
        throw TestFailure(description: "\(file):\(line) atteso \(expected), ottenuto \(actual)")
    }
}
