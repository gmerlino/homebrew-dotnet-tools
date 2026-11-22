# Homebrew .NET tools

Maintenance tap for FracturedJson CLI 1.1.0 and Dafny 4.11.0 on .NET 10 LTS.
These are custom builds, not upstream releases with official .NET 10 support.

## Install

```sh
brew install gmerlino/dotnet-tools/fracturedjson
brew install gmerlino/dotnet-tools/dafny
```

Both commands use an explicit Homebrew .NET 10 path. Dafny also puts that SDK on its
child-process PATH so C# compilation uses the same SDK. No shell-profile changes are needed.

## Changes

- FracturedJson: retarget CLI to net10.0; publish framework-dependent instead of embedding
  .NET 8. Preserve CLI version and formatting behavior. The runtime is updated through Homebrew.
- Dafny: retarget executable projects and generated C# projects to net10.0; select the
  .NET 10 SDK in global.json. Keep netstandard2.0 and net452 library targets unchanged.
- Coco parser generator: allow major runtime roll-forward only for this build-time tool.
- Keep the System.Linq.Async 6.0.1 assembly for binary compatibility with transitive
  dependencies. Use an explicit assembly alias to avoid collision with .NET 10 LINQ;
  qualify the existing ToObservable call using that alias.
- Build the Java runtime with Gradle 8 (no persistent daemon) and Java 21.
- Invoke dotnet build directly with build servers disabled; avoid the make jobserver
  hang observed after a successful build. Homebrew tests disable shared C# compilation.

## Validation

- FracturedJson upstream tests under .NET 10: 14,475 passed, 1 upstream skip.
- CLI output and exit codes identical to original for nested JSON, Unicode/CJK,
  JSONC/comments/trailing commas, minification and invalid input.
- Dafny full solution builds under .NET 10. Runtime tests: 63 passed; core tests: 10 passed.
- Dafny accepts a valid proof, rejects a false assertion, runs C# programs (including
  sequences/maps), and runs the Java target.
- The build reports upstream NuGet warnings, including Newtonsoft.Json 9.0.1 in test
  dependencies. Retargeting .NET does not constitute a full dependency security audit.

Validation was performed on Apple Silicon macOS. Other platforms have not been validated locally.

## Installed validation outcome

Installed: `fracturedjson 1.1.0_1`, `dafny 4.11.0_1`, `dotnet@10 10.0.404`
(runtime 10.0.15). Homebrew formula tests, linkage checks, style and strict audit pass.
The old `dotnet@8` keg was removed with normal dependency checks after validation.
No manual receipt edits were required: reinstalling regenerated both receipts.
Post-removal CLI checks pass and `brew missing` reports no missing dependencies.
Formula updates are triggered manually so compatibility patches can be reviewed against each upstream release.
