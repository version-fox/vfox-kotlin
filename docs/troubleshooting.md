# Troubleshooting

[中文](zh-CN/troubleshooting.md) | [English](troubleshooting.md)

## `kotlinc: command not found`

The plugin adds `<sdk>/bin` to `PATH`, but vfox's variables are applied by a
shell hook. Hook vfox into your shell with `vfox activate`: for bash, add
`eval "$(vfox activate bash)"` to `~/.bashrc`, then restart the shell. The
[quick start](https://vfox.dev/guides/quick-start.html) covers other shells. Then
check that a version is selected with `vfox current kotlin` and that the
variables are exported with `vfox env -s bash` (or your shell).

## Kotlin on PATH

If `vfox current kotlin` shows the version you selected but `kotlinc -version`
reports a different one, run `vfox doctor kotlin`. A `path.shadowed` warning
names the directory that supplies `kotlin` or `kotlinc` first. Starting with
vfox 1.1.1, the warning can also suggest a fix for that installation.

To keep both installations, adjust your shell startup file so vfox comes
first on `PATH`. With SDKMAN!, put the `vfox activate` line **after** the
SDKMAN! initialization block. With mise or asdf, check the order of the shim
directories and any version-specific `bin` directories.

If you no longer need the other copy, replace `<version>` with the version
installed by that manager and use the matching command.

- SDKMAN! — `sdk uninstall kotlin <version>`
- mise — `mise uninstall kotlin@<version>`
- asdf — `asdf uninstall kotlin <version>`

Open a new shell and run `vfox doctor kotlin` and `kotlinc -version` again.

## `kotlinc-native: command not found`

Kotlin/Native is a separate release asset and is only bundled when JetBrains
publishes a prebuilt compiler for your host (Linux x86_64, macOS x86_64/arm64
and Windows x86_64; there is no Linux arm64 build). If `kotlinc` works but
`kotlinc-native` does not, check `vfox --version`: bundling needs vfox 1.0.0 or
later, so upgrade and reinstall the release. A release without a native archive
for your host installs `kotlinc` only; see [versions.md](versions.md#kotlinnative)
for the archive names and which releases have one.

## `Kotlin/Native request failed`

The plugin could not check the native archive or fetch its `.sha256` file.
Check the URL and status or connection error in the message, then retry
when the host is reachable. A 404 still allows installation without the
missing file.

## `java: command not found` when running kotlinc

`kotlinc` and `kotlin` are JVM launchers; the plugin does not install Java.
Install a Java runtime (17 or newer) and make sure `java` is on `PATH`, for
example with the [vfox-java](https://github.com/version-fox/vfox-java) plugin.

## `WARNING: Checksum is not provided, skip verify...`

Kotlin releases before 1.9.0-RC have no `.sha256` asset on GitHub, so vfox cannot
verify them. The install still succeeds. From 1.9.0-RC on, a successful install
prints `Verifying checksum …` instead; see [versions.md](versions.md#checksums).

## `Checksum error`

The downloaded archive does not match the `.sha256` file. Re-run the install;
if it keeps failing, the download may be corrupted by a proxy. There is no
option to skip verification — choose a different release or network instead.

## `Current version information not detected.`

`PreInstall` sends a HEAD request to the GitHub release asset and this failed,
usually because the version does not exist or GitHub could not be reached.
Check the version with `vfox search kotlin` and retry; `vfox --debug install
kotlin@<version>` shows the request vfox made.

## `Current version checksum not detected.`

From 1.9.0-RC on, `PreInstall` also downloads the `.sha256` file that JetBrains
publishes beside each archive. If that download fails, the install stops with
this message. A network problem or a proxy that blocks GitHub is the usual
cause; retry, or use `vfox --debug install kotlin@<version>` to see the request.

## `vfox install kotlin@latest` fails

`latest` reads the Kotlin release table at kotlinlang.org. If that page cannot
be read, vfox stops with `get Kotlin releases failed: HTTP <status>` (or a
connection error). If the page is read but lists no `X.Y.Z` release, vfox stops
with `get Kotlin releases failed: no release in https://kotlinlang.org/docs/releases.html`.
`vfox use kotlin@latest` also resolves through `Available` and reports the same
release page errors. In both cases, install or select a version by number instead.
If `latest` reaches `PreInstall` unresolved instead, as with `vfox install --all`
when `.vfox.toml` specifies `kotlin = "latest"`, or `vfox exec kotlin@latest`,
`PreInstall` calls `Available` and propagates the same release page error.

## The compiler is installed but the version is old

`vfox use` selects a version that is already installed. Install the newer
release first (`vfox install kotlin@<version>`), then select it. Use
`vfox list kotlin` to see what is installed.
