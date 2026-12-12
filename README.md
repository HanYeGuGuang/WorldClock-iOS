# 世界时钟 (iOS)

SwiftUI，iOS 15+，iPhone / iPad。NTP 校时（24 个国家/地区服务器，默认自动依次尝试）、23 个城市（含夏令时自动切换）、每 10 分钟自动更新，断网回退系统时间。

四平台汇总与下载：<https://hanyeguguang.github.io>

版本号与 Android 端统一为 **2.0**（build 3）。

## 直接安装已编译好的版本

`Releases` 里下载 `WorldClock-v2.0-unsigned.ipa`（版本 2.0，build 3），然后：

1. 用 [Sideloadly](https://sideloadly.io/) 或 [AltStore](https://altstore.io/) 导入该 ipa
2. 填自己的 Apple ID，由工具重新签名
3. 自签证书 7 天有效，到期重签即可（App 数据不会丢）

> ipa 未签名，不能直接双击安装，也不能直接丢进 Xcode Devices。

## 方式一：Mac 上用 Xcode 编译（可长期使用）

1. `brew install xcodegen`，在本目录运行 `xcodegen generate`，得到 `WorldClock.xcodeproj`
2. Xcode 打开工程，在 Signing & Capabilities 选自己的 Team，把 Bundle Identifier 改成唯一值
3. 连上 iPhone 点 Run

没有 xcodegen 也可以：Xcode 里 File > New > Project > iOS App (SwiftUI)，把 `WorldClock/` 下的 4 个 `.swift` 和 `Assets.xcassets` 拖进去，删掉模板自带的同名文件。

## 方式二：云端编译（无需 Mac）

仓库自带 `.github/workflows/build-ipa.yml`，在 macOS runner 上用 XcodeGen + xcodebuild 编译，产物是未签名 ipa。

- **push 到 `main`**：只编译，ipa 作为 Actions artifact 保留 90 天
- **打 tag 并推送**（`git tag v2.0 && git push --tags`）：自动创建/更新同名 Release，把 `WorldClock-<tag>-unsigned.ipa` 作为附件挂上去
- 也可以在 Actions 页手动 Run workflow

```bash
git tag v2.0
git push origin v2.0
```

工作流关键点：`runs-on: macos-latest`（`macos-14-arm64-us-default` 这类配置在个人账号下不可用）、`CODE_SIGNING_ALLOWED=NO` 出未签名包、`permissions: contents: write` 允许写 Release。

## 目录结构

```
.github/workflows/build-ipa.yml   # 云端编译 + 自动发布
WorldClock/
  WorldClockApp.swift             # 入口
  NtpClient.swift                 # NTP 客户端（UDP 123）
  TimeService.swift               # 校时 / 城市时区 / 定时刷新
  ContentView.swift               # 界面
  Assets.xcassets/AppIcon.appiconset/icon-1024.png
project.yml                       # XcodeGen 配置（bundleIdPrefix com.example，iOS 15.0）
```

## 许可

MIT