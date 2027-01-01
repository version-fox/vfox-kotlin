# 更新日志

[中文](changes.md) | [English](../changes.md)

每个版本的用户可感知变更。GitHub 发布页列出了拉取请求。

## 未发布

- 当 SDKMAN!、mise 或 asdf 安装的 Kotlin 在 [PATH](troubleshooting.md#path-中的-kotlin) 中排在前面时，vfox 1.1.1 及以上版本会给出相应的处理建议（[#33](https://github.com/version-fox/vfox-kotlin/issues/33)）。

- 支持从 SDKMAN 的 `.sdkmanrc` 读取 Kotlin 版本（[#30](https://github.com/version-fox/vfox-kotlin/issues/30)）。
- 安装 Kotlin 1.9.23、1.9.24 和 1.9.25 时，现在只向 vfox 传递 Kotlin/Native 的摘要，去掉了 JetBrains 在校验文件中附带的文件名（[#27](https://github.com/version-fox/vfox-kotlin/issues/27)）。
- 发布页没有任何 `X.Y.Z` 发布版本时会报错并给出页面地址，vfox 可以重试，不会缓存空列表。
- 请求 Kotlin/Native 归档包或其校验文件失败时，`vfox install` 现在会报错。此前网络故障可能导致漏装 `kotlinc-native` 或跳过校验。404 仍表示可选文件不存在。
- `vfox link --detect kotlin` 现在能找到 Homebrew 和 Linuxbrew 在 `libexec` 下安装的编译器（[#19](https://github.com/version-fox/vfox-kotlin/issues/19)）。

## 0.1.5（2026-11-19）

- Kotlin 2.0.0 的预发布版 `2.0.0-Beta3` 至 `2.0.0-RC3` 现在会安装 `kotlinc-native`。版本比较丢掉了预发布标签（如 `-RC2`），因此这些版本请求的是 2.0 之前的 Kotlin/Native 归档包名称，而 JetBrains 没有为它们发布该文件。现在比较会保留该标签。`1.9.0-RC` 也会校验其 `.sha256` 文件，此前它被跳过了。

## 0.1.4（2026-11-18）

- 发布页无法读取时现在会报错：`Available` 抛出 `get Kotlin releases failed: HTTP <状态码>`（或连接错误），而不是列出空的版本列表，因此 `vfox search` 和 `vfox install kotlin@latest` 会说明原因。发布页未列出任何版本时，`latest` 也会给出明确的错误，而不再索引空列表。

## 0.1.3（2026-11-18）

- 修复 `latest` 报 `Current version information not detected.` 而安装失败的问题：发布页第一个表格列出的版本线（如 `2.4`）曾被 `Available` 当作版本，`latest` 因此解析为 `2.4`。现在 `Available` 只保留 `X.Y.Z` 形式的发布版本，`latest` 安装最新的发布版本。

## 0.1.2（2026-11-17）

- 将 Kotlin/Native 与 JVM 编译器一起安装。`PreInstall` 在有预编译归档包的主机上把 JetBrains 的原生编译器作为附加包下载，`EnvKeys` 把它的 `bin` 目录加入 `PATH`，于是 `kotlinc-native`、`konanc` 和 `klib` 与 `kotlinc` 一同可用。资源名称随版本选择（Kotlin 2.0 起有变化），并在 JetBrains 发布 `.sha256` 时单独校验。需要 vfox 1.0.0 或更新版本；没有原生编译包的主机仍可正常安装 JVM 编译器。Linux 和 Windows 的 E2E 套件现在会检查 `kotlinc-native -version`。
- 中英文 README 和文档，涵盖版本、从源码安装、开发、E2E、疑难解答以及本更新日志。
- `Available`、`PreInstall`、`EnvKeys` 和版本辅助函数的离线 hook 测试，由 **Test Plugin** 工作流中的 `vfox plugin test` 运行。
- Linux（Ubuntu 容器）和 Windows（Windows 容器）的 E2E 套件，各有对应的 GitHub Actions 工作流。它们安装固定版本的 vfox，从本仓库添加插件，安装编译器并检查 PATH 和版本输出。
- Go、Lua 和工作流的 lint 与格式检查（`gofmt`、`go vet`、stylua、lua-language-server、actionlint），工具版本固定，并提供 `stylua.toml` / `.luarc.json`。
- 使用 Apache SkyWalking Eyes 进行 Apache-2.0 头部检查，提供 `.licenserc.yaml`、`.license.tpl` 并为每个源文件添加头部。
- `opencode.jsonc` 允许本仓库中的 OpenCode 会话运行 `git push`、`gh pr create` 和 `gh pr comment`。
- `vfox link --detect kotlin` 纳入本机已有的 Kotlin 编译器——来自 SDKMAN、asdf、mise、Homebrew、IDE 自带目录、系统目录和 `KOTLIN_HOME`。编译器目录通过 `bin/kotlinc` 和 `build.txt` 识别，并按文件中的版本命名。需要 vfox 1.1.0 或更新版本；详见[link.md](link.md)。
- 仓库规范：`.gitattributes`、`.dockerignore`、扩充的 `.gitignore` 以及 Linux 开发容器。测试和 E2E 中固定的 vfox 版本现为 1.1.0。

## 0.1.1（2026-09-12）

- 发布迁移到共享的 `plugin-manifest-action` 工作流。维护者从 **Actions → Plugin → Run workflow** 发布；拉取请求只运行检查。

## 0.1.0（2024-03-28）

- 首个版本：从 JetBrains 的 GitHub 发布页安装 Kotlin 编译器，从 Kotlin 发布页解析 `latest`，从 1.9.0 起使用 `.sha256` 文件校验，并把 `<sdk>/bin` 加入 `PATH`。
