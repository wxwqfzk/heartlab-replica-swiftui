// swift-tools-version: 5.9
import PackageDescription

// 本地嵌入的判断算法库，源文件只读复制自 ecg-analyzer-build，未做修改。
// 部署目标由 iOS 17 调整为 iOS 16 以匹配 HeartLab 复刻工程。
let package = Package(
    name: "ECGKit",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(name: "ECGKit", targets: ["ECGKit"])
    ],
    targets: [
        .target(
            name: "ECGKit",
            path: "Sources/ECGKit"
        )
    ]
)
