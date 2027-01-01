# Versions

[中文](zh-CN/versions.md) | [English](versions.md)

A version is a Kotlin release number such as `2.0.0` or `1.9.24`. The plugin has
no distributions or suffixes: the version you type is the version of the
compiler you get.

## Installing

```bash
vfox install kotlin@2.1.0   # a specific release
vfox install kotlin@latest  # the newest release on the Kotlin release page
```

For `vfox install kotlin@latest`, vfox takes the first `X.Y.Z` release that the
`Available` hook lists from the
[Kotlin release details](https://kotlinlang.org/docs/releases.html#release-details)
table before calling `PreInstall`, and passes it the resolved version.
`vfox use kotlin@latest` resolves the version the same way but does not install
it, so that version must already be installed. If the page cannot be reached,
both commands fail with the error from `Available`. If a page answers 200 but
contains no `X.Y.Z` release, both commands stop with
`get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html`.
The failed hook leaves no available-version cache, so the next search retries the page.

`PreInstall` resolves `latest` itself only when vfox passes it on unresolved,
as with `vfox install --all` when `.vfox.toml` specifies `kotlin = "latest"`,
or `vfox exec kotlin@latest`. When the page contains no `X.Y.Z` release,
`PreInstall` propagates the same `Available` error:
`get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html`.

## Listing

```bash
vfox search kotlin
```

`Available` lists the `X.Y.Z` releases from the same table in page order, newest
first, and marks releases that are already installed. The release lines at the
top of that page, such as `2.4`, are not versions and are skipped. The table is
upstream's, so a release appears here as soon as JetBrains adds it.

## Selecting

```bash
vfox use kotlin@2.1.0          # current shell session
vfox use --project kotlin@2.1.0 # this project
vfox use --global kotlin@2.1.0 # every new shell
vfox current kotlin            # the selected version
```

`EnvKeys` adds `<sdk>/bin` to `PATH`, which is where the `kotlinc`, `kotlin`,
`kotlinc-jvm` and `kotlinc-js` launchers live inside the installed archive. It
also adds the Kotlin/Native compiler's `bin` directory when one is installed.
A shell hook must be active for the variables to be applied; see vfox's
[quick start](https://vfox.dev/guides/quick-start.html).

### .sdkmanrc

If your project already has an [SDKMAN version file](https://sdkman.io/usage/#env),
install the named Kotlin version. For example, this file selects Kotlin
`2.1.0` independently of the Java entry:

```properties
java=21.0.4-tem
kotlin=2.1.0
```

The last nonempty `kotlin=` entry wins after removing whitespace and `#` comments.
Without one, the file does not select a Kotlin version. vfox enables
[legacy version files](https://vfox.dev/guides/configuration.html) by default
and gives `.vfox.toml` priority over `.sdkmanrc`.

The shell hook needs vfox 1.1.0 or later to update the selected Kotlin version
when you change directories or edit `.sdkmanrc`. With vfox 1.0.x, the shell
may keep the first version it selected.

With vfox 1.1.1, run `vfox current kotlin` in the project to check the selection.
In 1.1.0 the shell hook reads the file, but `current` does not show that selection.

## Kotlin/Native

Kotlin/Native is not part of the `kotlin-compiler` archive: JetBrains publishes
it as a separate asset. `PreInstall` adds it as an additional package whenever
a prebuilt compiler exists for the host, so a single `vfox install` provides
both toolchains:

```bash
kotlinc-native -version
kotlinc-native hello.kt -o hello
```

| Host | From 2.0.0-Beta3 on | Earlier releases |
| --- | --- | --- |
| Linux x86_64 | `kotlin-native-prebuilt-linux-x86_64-<version>.tar.gz` | `kotlin-native-linux-x86_64-<version>.tar.gz` |
| macOS x86_64 | `kotlin-native-prebuilt-macos-x86_64-<version>.tar.gz` | `kotlin-native-macos-x86_64-<version>.tar.gz` |
| macOS arm64 | `kotlin-native-prebuilt-macos-aarch64-<version>.tar.gz` | `kotlin-native-macos-aarch64-<version>.tar.gz` |
| Windows x86_64 | `kotlin-native-prebuilt-windows-x86_64-<version>.zip` | `kotlin-native-windows-x86_64-<version>.zip` |

The archive name changed in Kotlin 2.0.0-Beta3; 2.0.0-Beta1 and 2.0.0-Beta2 keep
the old name, as do all earlier releases. The plugin looks for the archive of
each release and verifies it against its `.sha256` file when JetBrains publishes
one. Not every release has one: 1.8.22 does, but the plugin finds none for 1.5.20
on Linux x86_64.
A release without one installs the JVM compiler only. There is no prebuilt native
compiler for Linux arm64, so those hosts also get the JVM compiler only. Bundling
the native compiler requires vfox 1.0.0 or later.

Like `kotlinc`, `kotlinc-native` is a JVM launcher and needs Java on `PATH`.

## Checksums

JetBrains publishes a `.sha256` file beside each compiler archive from 1.9.0-RC
on; 1.9.0-Beta has none. For those releases `PreInstall` returns the digest to
vfox, so the install ends with `Verifying checksum …` and a download that does
not match the file fails with `Checksum error`.

Releases before 1.9.0-RC have no such asset. They still install, but vfox prints
`WARNING: Checksum is not provided, skip verify...`. This is expected; see
[troubleshooting.md](troubleshooting.md) if an older release fails for another
reason.

## Already installed compilers

If a compiler from SDKMAN, asdf, mise, Homebrew, an IDE, the system package
manager or `KOTLIN_HOME` is already on the machine, adopt it instead of
downloading another copy with `vfox link --detect kotlin` (vfox 1.1.0 or later).
The locations it searches, how compilers are named and linking by hand are
described in [link.md](link.md).

## Java

The Kotlin compiler is a JVM program. A Java runtime (17 or newer) must already
be on `PATH` before `kotlinc` or `kotlin` can run; the plugin does not install
one. Use the [vfox-java](https://github.com/version-fox/vfox-java) plugin for
that.
