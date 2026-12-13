import Foundation

struct UpdateInfo: Identifiable {
    let id = UUID()
    let version: String
    let notes: String
    let url: URL?
    /// 显示用:去掉前导 v(GitHub 的 tag 常写作 v1.2,界面里统一加 "v" 前缀)
    var displayVersion: String {
        (version.hasPrefix("v") || version.hasPrefix("V")) ? String(version.dropFirst()) : version
    }
}

enum VersionCompare {
    /// 点分数字版本比较("1.10" > "1.9",忽略前导 v);remote 比 local 新返回 true
    static func isNewer(_ remote: String, than local: String) -> Bool {
        func parts(_ text: String) -> [Int] {
            var t = Substring(text)
            if t.first == "v" || t.first == "V" { t = t.dropFirst() }
            var result: [Int] = t.split(separator: ".").prefix(4).map { piece in
                Int(piece.prefix(while: { ch in ch.isNumber })) ?? 0
            }
            while result.count < 4 { result.append(0) }
            return result
        }
        let a = parts(remote), b = parts(local)
        for i in 0..<4 where a[i] != b[i] { return a[i] > b[i] }
        return false
    }
}

/// 检查更新:读取 version.json 与当前版本比较。
/// 支持自己的 version.json,或 GitHub Releases 接口(https://api.github.com/repos/用户/仓库/releases/latest)。
/// version.json 示例:{"version":"1.2","notes":"更新说明","url":"https://…","ios":"https://…(可选,优先)"}
@MainActor
final class UpdateService: ObservableObject {
    /// 更新地址(version.json 的链接)。用 set_update_url.py 替换这个占位符。注意 iOS 默认只允许 https。
    static let updateURL = "https://api.github.com/repos/HanYeGuGuang/WorldClock-iOS/releases/latest"

    @Published var available: UpdateInfo?     // 发现新版本 → 弹窗
    @Published var message: String?           // 手动检查的结果提示
    private var checkedOnLaunch = false

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    /// 每次打开 App 只静默检查一次:没有新版本、失败或未配置时不打扰用户
    func checkOnLaunch() async {
        guard !checkedOnLaunch else { return }
        checkedOnLaunch = true
        await check(silent: true)
    }

    func check(silent: Bool) async {
        guard let url = URL(string: Self.updateURL),
              let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" else {
            if !silent { message = "尚未配置更新地址(见 set_update_url.py)" }
            return
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 6)
        request.setValue("WorldClock-iOS", forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let version = (obj["version"] as? String) ?? (obj["tag_name"] as? String), !version.isEmpty else {   // tag_name:GitHub Releases 接口
                throw URLError(.badServerResponse)
            }
            if VersionCompare.isNewer(version, than: currentVersion) {
                let link = (obj["ios"] as? String) ?? (obj["html_url"] as? String) ?? (obj["url"] as? String)   // GitHub 的 url 字段是接口地址,所以先取 html_url
                var target: URL?
                if let link = link, let u = URL(string: link), let s = u.scheme?.lowercased(), s == "https" || s == "http" {
                    target = u                      // 只允许打开 http(s) 链接
                }
                available = UpdateInfo(version: version, notes: (obj["notes"] as? String) ?? (obj["body"] as? String) ?? "", url: target)
            } else if !silent {
                message = "已是最新版本 v\(currentVersion)"
            }
        } catch {
            if !silent { message = "检查更新失败(未联网或更新地址不可用)" }
        }
    }
}
