// swift-tools-version: 6.2
//
//  Package.swift
//  AKLiquidGlassText
//
//  Created by Ashish Kakkad on 09/12/26.
//  Copyright © 2026 Ashish Kakkad. All rights reserved.
//
import PackageDescription

let package = Package(
    name: "AKLiquidGlassText",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "AKLiquidGlassText", targets: ["AKLiquidGlassText"])
    ],
    targets: [
        .target(name: "AKLiquidGlassText")
    ]
)
