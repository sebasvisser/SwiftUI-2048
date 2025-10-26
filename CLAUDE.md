# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a SwiftUI-based iOS/macOS application named "20488" using Swift's modern testing framework (Swift Testing) rather than XCTest.

**Key Architecture:**
- **App Entry**: `_0488App.swift` - Standard SwiftUI App lifecycle
- **Main View**: `ContentView.swift` - Root view structure
- **Testing Framework**: Swift Testing (using `@Test` macro instead of XCTest)
- **Target Structure**: Single main target (20488) with unit tests (20488Tests) and UI tests (20488UITests)

## Essential Commands

### Building
```bash
# Build the project
xcodebuild -scheme 20488 -configuration Debug build

# Build for release
xcodebuild -scheme 20488 -configuration Release build

# Clean build folder
xcodebuild -scheme 20488 clean
```

### Running Tests
```bash
# Run all tests
xcodebuild -scheme 20488 test

# Run only unit tests
xcodebuild -scheme 20488 -only-testing:20488Tests test

# Run only UI tests
xcodebuild -scheme 20488 -only-testing:20488UITests test

# Run a specific test function (Swift Testing syntax)
xcodebuild -scheme 20488 -only-testing:20488Tests/_0488Tests/example test
```

### Simulator Management
```bash
# List available simulators
xcrun simctl list devices

# Boot a specific simulator
xcrun simctl boot "iPhone 15 Pro"

# Launch the app in simulator (after building)
xcrun simctl install booted <path-to-app>
xcrun simctl launch booted com.yourcompany.20488
```

## Testing Framework Notes

This project uses **Swift Testing** (not XCTest). Key differences:

- Use `@Test` attribute instead of `test` prefix or `XCTestCase` subclass
- Import `Testing` framework instead of `XCTest`
- Use `#expect()` macro instead of `XCTAssert*()`
- Tests are defined as structs with `@Test` methods, not classes
- Supports async/await natively in test methods

**Example test structure:**
```swift
import Testing
@testable import _0488

struct MyFeatureTests {
    @Test func myTestCase() async throws {
        #expect(someValue == expectedValue)
    }
}
```

## Project Structure

```
20488/                          # Main application target
├── _0488App.swift             # App entry point
├── ContentView.swift          # Root view
└── Assets.xcassets/           # Asset catalog

20488Tests/                     # Unit tests (Swift Testing)
├── _0488Tests.swift           # Test suite

20488UITests/                   # UI tests (Swift Testing)
├── _0488UITests.swift         # UI test suite
└── _0488UITestsLaunchTests.swift  # Launch tests
```

## Development Notes

**Module Naming**: The main module is named `_0488` (note the underscore prefix) due to Swift's requirement that module names cannot start with digits.

**Swift Version**: This project uses modern Swift features including Swift Testing framework (introduced in Swift 5.9+).

**Deployment Target**: Verify deployment target in Xcode project settings before building for specific iOS/macOS versions.
