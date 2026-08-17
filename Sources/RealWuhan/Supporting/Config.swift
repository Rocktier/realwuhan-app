import Foundation

struct AppConfig {
    let baseURL: URL
    let manifestPath: String
    let cityPackagesPath: String
    let contentPath: String
    let appName: String

    static let `default` = AppConfig(
        baseURL: URL(string: "https://realwuhan.com")!,
        manifestPath: "/content-manifest.json",
        cityPackagesPath: "/city-packages",
        contentPath: "/content",
        appName: "PocketWuhan"
    )
}

enum Config {
    static var baseURL: URL { AppConfig.default.baseURL }
    static var manifestPath: String { AppConfig.default.manifestPath }
    static var cityPackagesPath: String { AppConfig.default.cityPackagesPath }
    static var contentPath: String { AppConfig.default.contentPath }
    static var appName: String { AppConfig.default.appName }
}
