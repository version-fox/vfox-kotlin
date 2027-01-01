# 版本

[中文](versions.md) | [English](../versions.md)

版本号就是 Kotlin 的发布号，例如 `2.0.0` 或 `1.9.24`。本插件没有发行版或后缀：
你输入的版本号就是得到的编译器版本。

## 安装

```bash
vfox install kotlin@2.1.0   # 指定版本
vfox install kotlin@latest  # Kotlin 发布页上的最新版本
```

对于 `vfox install kotlin@latest`，vfox 会在调用 `PreInstall` 前，取 `Available` hook 从
[Kotlin 发布详情](https://kotlinlang.org/docs/releases.html#release-details)表格中列出的
第一个 `X.Y.Z` 发布版本，并把解析后的版本传给它。`vfox use kotlin@latest` 也以相同方式
解析版本，但不会安装，因此该版本必须已经安装。如果无法访问页面，两个命令都会以
`Available` 的错误停止。如果页面返回 200，但没有列出任何 `X.Y.Z` 发布版本，两个命令都会以
`get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html` 停止。
失败的 hook 不会留下可用版本缓存，因此下一次搜索会重新请求页面。

只有当 vfox 原样传入未解析的 `latest` 时，`PreInstall` 才会自行解析它，例如
`.vfox.toml` 中指定 `kotlin = "latest"` 的 `vfox install --all`，或
`vfox exec kotlin@latest`。如果页面没有 `X.Y.Z` 发布版本，`PreInstall` 会直接传递同一个
`Available` 错误：
`get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html`。

## 列出

```bash
vfox search kotlin
```

`Available` 按页面顺序列出同一张表格中的 `X.Y.Z` 发布版本，最新的在前，并标出已安装的版本。
页面顶部的版本线（如 `2.4`）不是发布版本，会被跳过。
表格来自上游，因此 JetBrains 一发布新版本，它就会出现在这里。

## 选择

```bash
vfox use kotlin@2.1.0           # 当前 shell 会话
vfox use --project kotlin@2.1.0 # 当前项目
vfox use --global kotlin@2.1.0  # 所有新 shell
vfox current kotlin             # 当前选中的版本
```

`EnvKeys` 把 `<sdk>/bin` 加入 `PATH`，归档包中的 `kotlinc`、`kotlin`、
`kotlinc-jvm` 和 `kotlinc-js` 启动脚本就在该目录；如果安装了 Kotlin/Native，它的
`bin` 目录也会加入。要应用这些变量，必须启用 shell hook，参见 vfox 的
[快速开始](https://vfox.dev/guides/quick-start.html)。

### .sdkmanrc

如果项目已有 [SDKMAN 版本文件](https://sdkman.io/usage/#env)，请先安装其中指定的 Kotlin 版本。
例如，以下配置选择 Kotlin `2.1.0`，不受 Java 版本影响。

```properties
java=21.0.4-tem
kotlin=2.1.0
```

插件去掉空白字符和 `#` 注释后，取最后一个非空的 `kotlin=` 值。没有这样的配置时，
该文件不会指定 Kotlin 版本。vfox 默认启用
[`legacyVersionFile`](https://vfox.dev/guides/configuration.html)。
同一目录下的 `.vfox.toml` 优先于 `.sdkmanrc`。

要让 shell hook 在切换目录或编辑 `.sdkmanrc` 后自动更新选中的 Kotlin 版本，
需要 vfox 1.1.0 或更新版本。在 vfox 1.0.x 中，shell 可能会沿用最初选中的版本。

使用 vfox 1.1.1 时，可以在项目目录运行 `vfox current kotlin` 查看选择结果。
在 1.1.0 中，shell hook 会读取该文件，但 `current` 不会显示由它选中的版本。

## Kotlin/Native

Kotlin/Native 不在 `kotlin-compiler` 归档包中，而是 JetBrains 单独发布的资源。
只要主机有对应的预编译编译器，`PreInstall` 就会把它作为附加包一起下载，因此一次
`vfox install` 就能同时获得两套工具链：

```bash
kotlinc-native -version
kotlinc-native hello.kt -o hello
```

| 主机 | 2.0.0-Beta3 及以后 | 更早的版本 |
| --- | --- | --- |
| Linux x86_64 | `kotlin-native-prebuilt-linux-x86_64-<version>.tar.gz` | `kotlin-native-linux-x86_64-<version>.tar.gz` |
| macOS x86_64 | `kotlin-native-prebuilt-macos-x86_64-<version>.tar.gz` | `kotlin-native-macos-x86_64-<version>.tar.gz` |
| macOS arm64 | `kotlin-native-prebuilt-macos-aarch64-<version>.tar.gz` | `kotlin-native-macos-aarch64-<version>.tar.gz` |
| Windows x86_64 | `kotlin-native-prebuilt-windows-x86_64-<version>.zip` | `kotlin-native-windows-x86_64-<version>.zip` |

从 2.0.0-Beta3 起，归档包名称带有 `prebuilt` 段。2.0.0-Beta1 和 2.0.0-Beta2 以及更早的版本仍使用旧名称。插件会为每个版本查找对应的归档包，找到即安装，并在 JetBrains 提供 `.sha256` 时用它校验。并非每个版本都有：1.8.22 有，但插件在 Linux x86_64 上找不到 1.5.20 的归档包。没有归档包的版本只会安装 JVM 编译器；Linux arm64 没有预编译的原生编译器，这些主机同样只安装 JVM 编译器。附带原生编译器需要 vfox 1.0.0 或更新版本。

和 `kotlinc` 一样，`kotlinc-native` 也是 JVM 启动脚本，需要 `PATH` 上有 Java。

## 校验和

从 1.9.0-RC 起，JetBrains 会在每个编译器归档包旁发布 `.sha256` 文件（1.9.0-Beta 没有）。这些版本的
`PreInstall` 会把摘要交给 vfox，因此安装会显示 `Verifying checksum …`，下载与文件
不匹配时会以 `Checksum error` 失败。

1.9.0-RC 之前的版本没有该文件。它们仍能安装，但 vfox 会打印
`WARNING: Checksum is not provided, skip verify...`。这是预期行为；若旧版本因其他
原因安装失败，参见[疑难解答](troubleshooting.md)。

## 本机已有的编译器

机器上若已有来自 SDKMAN、asdf、mise、Homebrew、IDE、系统包管理器或 `KOTLIN_HOME` 的编译器，
可以用 `vfox link --detect kotlin` 直接纳入，而不必再下载一份（需要 vfox 1.1.0 或更新版本）。
插件会扫描哪些位置、如何命名，以及手工纳入的方法，参见 [link.md](link.md)。

## Java

Kotlin 编译器是 JVM 程序。运行 `kotlinc` 或 `kotlin` 前，`PATH` 上必须已有 Java
运行时（17 或更新）；本插件不会安装 Java。需要的话请使用
[vfox-java](https://github.com/version-fox/vfox-java) 插件。
