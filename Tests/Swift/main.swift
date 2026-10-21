import Foundation

rulesTests()
routineTests()
usageTests()

print("\n\(testCount - testFailures)/\(testCount) passati")
exit(testFailures == 0 ? 0 : 1)
