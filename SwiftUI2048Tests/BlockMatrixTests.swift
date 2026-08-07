//
//  BlockMatrixTests.swift
//  SwiftUI2048Tests
//
//  Covers the board container: indexing order, mutation, and bounds safety.
//

import XCTest

final class BlockMatrixTests: XCTestCase {

    func testStartsEmpty() {
        let matrix = BlockMatrix<IdentifiedBlock>()
        XCTAssertEqual(matrix.size, 4)
        XCTAssertTrue(matrix.flatten.isEmpty)
        for y in 0..<matrix.size {
            for x in 0..<matrix.size {
                XCTAssertNil(matrix[(x, y)])
            }
        }
    }

    func testPlaceAndSubscriptUseXThenYOrder() {
        var matrix = BlockMatrix<IdentifiedBlock>()
        matrix.place(IdentifiedBlock(id: 1, number: 2), to: (3, 1))

        XCTAssertEqual(matrix[(3, 1)]?.number, 2)
        XCTAssertNil(matrix[(1, 3)], "index is (x, y), not (y, x)")
        XCTAssertEqual(matrix.flatten.count, 1)
        XCTAssertEqual(matrix.flatten.first?.index.0, 3)
        XCTAssertEqual(matrix.flatten.first?.index.1, 1)
    }

    func testPlaceNilClearsCell() {
        var matrix = BlockMatrix<IdentifiedBlock>()
        matrix.place(IdentifiedBlock(id: 1, number: 2), to: (0, 0))
        matrix.place(nil, to: (0, 0))
        XCTAssertNil(matrix[(0, 0)])
    }

    func testOutOfBoundsAccessIsSafe() {
        var matrix = BlockMatrix<IdentifiedBlock>()

        XCTAssertNil(matrix[(-1, 0)])
        XCTAssertNil(matrix[(0, -1)])
        XCTAssertNil(matrix[(4, 0)])
        XCTAssertNil(matrix[(0, 4)])

        matrix.place(IdentifiedBlock(id: 1, number: 2), to: (4, 4))
        XCTAssertTrue(matrix.flatten.isEmpty, "out-of-bounds place must be a no-op, not a crash")
    }

    func testCustomSize() {
        var matrix = BlockMatrix<IdentifiedBlock>(size: 5)
        XCTAssertEqual(matrix.size, 5)
        matrix.place(IdentifiedBlock(id: 1, number: 2), to: (4, 4))
        XCTAssertEqual(matrix[(4, 4)]?.number, 2)
    }

}
