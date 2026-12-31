# Using compilers that are already on the machine

[中文](zh-CN/link.md) | [English](link.md)

If a Kotlin compiler is already on the machine — from SDKMAN, asdf, mise,
Homebrew, an IDE bundle, the system package manager or `KOTLIN_HOME` —
`vfox link --detect kotlin` adopts it instead of downloading another copy. It
needs vfox 1.1.0 or later (`vfox --version`); older vfox releases ignore the
plugin's `Detect` hook.

```bash
vfox link --detect kotlin
```

vfox lists what the plugin found and links what you pick. Add `-y` to link
everything without asking:

```bash
vfox link --detect -y kotlin
```

Afterwards `vfox use kotlin@...` works as usual: `vfox list kotlin` marks
linked versions `(linked → <path>)`, and `vfox uninstall` removes only the
link, leaving the compiler where it is.

## What it finds

- SDKMAN (`~/.sdkman/candidates/kotlin`), asdf and mise installs
- Homebrew and Linuxbrew kegs, and the system directories
  (`/usr/share/kotlinc`, `/opt/kotlinc`, `/usr/local/kotlinc`, and the folders
  directly under `/opt` and `/usr/local`)
- IntelliJ IDEA and JetBrains Toolbox bundles, which keep the compiler under
  `plugins/kotlin/kotlinc`
- Scoop apps and the usual Windows locations under `Program Files` and
  `USERPROFILE`
- The path pointed to by `KOTLIN_HOME`

Paths under a `.vfox` directory, where vfox keeps its installs, are never
offered, so a compiler vfox already installed is not detected again.

Unreleased: for asdf and mise, detection checks both `<version>/bin` and
`<version>/kotlinc/bin` and skips moving aliases such as `2`, `2.4` and
`latest`. On Windows it also checks `%LOCALAPPDATA%\mise\installs\kotlin`.

Unreleased: for Homebrew and Linuxbrew, detection now finds the compiler
in `opt/kotlin/libexec`. The keg's own `bin` contains only wrappers, so
release 0.1.5 skips this installation.

## Version names

By default, a compiler is named after the version in its `build.txt`,
such as `1.9.0` or `2.0.0`. A directory counts as a
compiler home when it holds both a `bin/kotlinc` launcher (or `kotlinc.bat`
on Windows) and a `build.txt` or `lib/kotlin-compiler.jar`. If `build.txt` is
missing, the version is taken from the directory name if that starts with one,
such as `2.0.0` or `2.0.0-system`; a home with neither is skipped. Results are
deduplicated and sorted by version, so the list is stable.

Unreleased: for asdf and mise, the full version directory name takes
precedence over `build.txt`. For example, `2.0.0-RC2/kotlinc` is named
`2.0.0-RC2`, not `2.0.0`.

## Linking by hand

Where `--detect` does not look, point at the directory by hand. It is the
compiler home itself, the directory that holds `bin`:

```bash
vfox link kotlin@2.0.0-system /opt/my-kotlin
vfox use --global kotlin@2.0.0-system
```

Remember that `kotlinc` needs a Java runtime on `PATH` (see
[versions.md](versions.md#java)).
