// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MendMarkRepairAtelierSupport",
    platforms: [.iOS(.v17)],
    products: [.library(name: "MendMarkRepairAtelierSupport", targets: ["MendMarkRepairAtelierSupport"])],
    targets: [.target(name: "MendMarkRepairAtelierSupport", path: "MendMarkRepairAtelierSupport")]
)
