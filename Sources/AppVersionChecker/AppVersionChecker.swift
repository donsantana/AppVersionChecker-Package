// The Swift Programming Language
// https://docs.swift.org/swift-book

import SwiftUI
import StoreKit
import Combine


@MainActor
public final class AppVersionChecker: ObservableObject {
    public static let shared = AppVersionChecker()
    @Published public var isUpdateAvailable: Bool = false
    @Published public var appStoreVersion: String?
    @Published public var appStoreUrl: URL?
    @Published public var errorMessage: String?
    
    // Check by App Store numeric id (preferred) or comment and use checkForUpdate(bundleID:)
    public func checkForUpdate(appID: String) async {
        await fetchAppStoreInfo(urlString: "https://itunes.apple.com/lookup?id=\(appID)")
    }
    
    // Alternative: check by bundle identifier
    public func checkForUpdate(bundleID: String) async {
        await fetchAppStoreInfo(urlString: "https://itunes.apple.com/lookup?bundleId=\(bundleID)")
    }
    
    private func fetchAppStoreInfo(urlString: String) async {
        do {
            guard let url = URL(string: urlString) else {
                throw URLError(.badURL)
            }
            let (data, _) = try await URLSession.shared.data(from: url)
            guard
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                let results = json["results"] as? [[String: Any]],
                let first = results.first,
                let version = first["version"] as? String
            else {
                throw NSError(domain: "AppUpdateChecker", code: 0, userInfo: [NSLocalizedDescriptionKey: "No results"])
            }
            
            self.appStoreVersion = version
            if let trackViewUrl = first["trackViewUrl"] as? String {
                self.appStoreUrl = URL(string: trackViewUrl)
            }
            self.isUpdateAvailable = self.isNewVersionAvailable(appStoreVersion: version)
        } catch {
            self.errorMessage = error.localizedDescription
            self.isUpdateAvailable = false
        }
    }
    
    private func isNewVersionAvailable(appStoreVersion: String) -> Bool {
        guard let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            return false
        }
        return compareVersions(appStoreVersion, current) == .orderedDescending
    }
    
    // Semantic version comparator: returns comparison of v1 vs v2
    private func compareVersions(_ v1: String, _ v2: String) -> ComparisonResult {
        let parts1 = v1.split(separator: ".").map { Int($0) ?? 0 }
        let parts2 = v2.split(separator: ".").map { Int($0) ?? 0 }
        let maxCount = max(parts1.count, parts2.count)
        for i in 0..<maxCount {
            let a = i < parts1.count ? parts1[i] : 0
            let b = i < parts2.count ? parts2[i] : 0
            if a < b { return .orderedAscending }
            if a > b { return .orderedDescending }
        }
        return .orderedSame
    }
}
