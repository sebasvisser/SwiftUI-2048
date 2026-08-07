//
//  BlockMatrix.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

import Foundation

protocol Block {

    associatedtype Value

    var number: Value { get set }

}

struct IndexedBlock<T> where T: Block {

    typealias Index = BlockMatrix<T>.Index

    let index: Self.Index
    let item: T

}

struct BlockMatrix<T> : CustomDebugStringConvertible where T: Block {

    /// (x, y) — column first, row second.
    typealias Index = (Int, Int)

    let size: Int
    private var matrix: [[T?]]

    init(size: Int = 4) {
        self.size = size
        self.matrix = Array(repeating: Array(repeating: nil, count: size), count: size)
    }

    var debugDescription: String {
        matrix.map { row -> String in
            row.map {
                if let block = $0 {
                    return String(describing: block.number)
                } else {
                    return " "
                }
            }.joined(separator: "\t")
        }.joined(separator: "\n")
    }

    var flatten: [IndexedBlock<T>] {
        return self.matrix.enumerated().flatMap { (y: Int, element: [T?]) in
            element.enumerated().compactMap { (x: Int, element: T?) in
                guard let element = element else {
                    return nil
                }
                return IndexedBlock(index: (x, y), item: element)
            }
        }
    }

    subscript(index: Self.Index) -> T? {
        guard isIndexValid(index) else {
            return nil
        }

        return matrix[index.1][index.0]
    }

    /// Place a block at a specific location. Out-of-range indices are ignored
    /// rather than trapping, matching the read side's tolerant behavior.
    /// - Parameter block: The block to place, or nil to clear the cell
    /// - Parameter to: Destination location
    mutating func place(_ block: T?, to: Self.Index) {
        guard isIndexValid(to) else {
            return
        }

        matrix[to.1][to.0] = block
    }

    private func isIndexValid(_ index: Self.Index) -> Bool {
        return index.0 >= 0 && index.0 < size
            && index.1 >= 0 && index.1 < size
    }

}
