# 疑难解答

[中文](troubleshooting.md) | [English](../troubleshooting.md)

## `kotlinc: command not found`

插件会把 `<sdk>/bin` 加入 `PATH`，但 vfox 的变量由 shell hook 应用。请用 `vfox activate`
把 vfox 接入 shell：bash 下在 `~/.bashrc` 中加入 `eval "$(vfox activate bash)"`，然后重启 shell。
其他 shell 请参照[快速开始](https://vfox.dev/guides/quick-start.html)。然后用
`vfox current kotlin` 检查是否已选中版本，用 `vfox env -s bash`（或你的 shell）查看导出的变量。

## PATH 中的 Kotlin

如果 `vfox current kotlin` 显示的是你选定的版本，`kotlinc -version` 显示的却是另一个版本，
请运行 `vfox doctor kotlin`。`path.shadowed` 警告会指出哪个目录中的 `kotlin` 或 `kotlinc`
排在了前面。从 vfox 1.1.1 起，警告还可以针对该安装来源给出处理建议。

想保留两套 Kotlin，可以调整 shell 启动文件，让 vfox 的目录排在 `PATH` 前面。
使用 SDKMAN! 时，把 `vfox activate` 那一行移到 SDKMAN! 初始化代码**之后**。
使用 mise 或 asdf 时，检查 shims 目录以及具体版本的 `bin` 目录在 `PATH` 中的顺序。

如果不再需要另一套 Kotlin，把 `<version>` 替换为对应工具安装的版本号，选择相应的命令卸载。

- SDKMAN! — `sdk uninstall kotlin <version>`
- mise — `mise uninstall kotlin@<version>`
- asdf — `asdf uninstall kotlin <version>`

重新打开 shell，再运行 `vfox doctor kotlin` 和 `kotlinc -version` 确认。

## `kotlinc-native: command not found`

Kotlin/Native 是单独的发布资源，只有当 JetBrains 为主机提供预编译编译器时才会附带
（Linux x86_64、macOS x86_64/arm64 和 Windows x86_64；没有 Linux arm64 版本）。如果
`kotlinc` 可用但 `kotlinc-native` 不可用，请用 `vfox --version` 检查版本：附带原生编译器
需要 vfox 1.0.0 或更新版本，升级后请重新安装该版本。某个版本没有适合你主机的原生归档包时，
只会安装 `kotlinc`；归档包名称和哪些版本有归档包，见[版本](versions.md#kotlinnative)。

## `Kotlin/Native request failed`

插件无法检查原生归档包或获取其 `.sha256` 文件。请查看消息中的 URL 和 HTTP 状态码或连接错误，
待服务恢复后重试。如果服务器返回 404，插件仍会跳过缺失的文件并继续安装。

## 运行 kotlinc 时出现 `java: command not found`

`kotlinc` 和 `kotlin` 是 JVM 启动脚本；本插件不安装 Java。请安装 Java 运行时
（17 或更新）并确保 `java` 在 `PATH` 中，例如使用
[vfox-java](https://github.com/version-fox/vfox-java) 插件。

## `WARNING: Checksum is not provided, skip verify...`

1.9.0-RC 之前的 Kotlin 版本在 GitHub 上没有 `.sha256` 文件，因此 vfox 无法校验。
安装仍会成功。从 1.9.0-RC 起，安装成功时会显示 `Verifying checksum …`；
详见[版本](versions.md#校验和)。

## `Checksum error`

下载到的归档包与 `.sha256` 文件不一致。重新安装试试；如果持续失败，可能是代理
损坏了下载。没有跳过校验的选项——请换一个版本或换网络。

## `Current version information not detected.`

`PreInstall` 向 GitHub 发布资源发送 HEAD 请求，但请求失败，通常是版本不存在或
无法访问 GitHub。请用 `vfox search kotlin` 检查版本后重试；
`vfox --debug install kotlin@<version>` 会显示 vfox 发出的请求。

## `Current version checksum not detected.`

从 1.9.0-RC 起，`PreInstall` 还会下载 JetBrains 在每个归档包旁发布的 `.sha256` 文件。下载失败时
安装会以此错误停止。通常是网络问题，或代理拦截了 GitHub 的访问；请重试，或用
`vfox --debug install kotlin@<version>` 查看请求。

## `vfox install kotlin@latest` 失败

`latest` 会读取 kotlinlang.org 上的 Kotlin 发布表格。如果无法读取该页面，vfox 会
以 `get Kotlin releases failed: HTTP <状态码>`（或连接错误）停止。如果页面可以读取，但没有
列出任何 `X.Y.Z` 发布版本，vfox 会以 `get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html`
停止。`vfox use kotlin@latest` 同样通过 `Available` 解析，并报告相同的发布页错误。
这两种情况都请改用具体版本号安装或选择版本。如果 `latest` 以未解析形式传到 `PreInstall`，
例如 `.vfox.toml` 中指定 `kotlin = "latest"` 的 `vfox install --all`，或
`vfox exec kotlin@latest`，`PreInstall` 会调用 `Available`，并向上传递相同的发布页错误。

## 编译器已安装但版本较旧

`vfox use` 选择的是已安装的版本。请先安装新版本
（`vfox install kotlin@<version>`），再选中它。用 `vfox list kotlin` 查看已安装的版本。
