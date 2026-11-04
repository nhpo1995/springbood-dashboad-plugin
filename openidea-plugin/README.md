# Spring Boot Dashboard for openIDEA

This custom port requires the companion modified OpenIDEA host, based on upstream v0.1.35 and tagged `v0.1.35-spring.2`. The unmodified API 0.1 host cannot load the new workbench permissions/imports. The VS Code extension remains usable in the parent repository.

## OpenIDEA v0.1.35 migration

The custom host is based on upstream tag `v0.1.35`, commit `eefe166cf73b23bafaddc72917b4fb8f7c76cfae`, in the sibling `../openidea` checkout. The original `openidea-host` and its patch remain references for the earlier base. Current migration and verification status is recorded in `../docs/superpowers/plans/2026-11-04-openidea-0135-custom-progress.md`; older test results do not establish compatibility with the new build.

From the dashboard repository, select the new host explicitly:

```powershell
./scripts/build-openidea-plugin.ps1
./scripts/build-openidea-host.ps1 -HostPath ../openidea
./scripts/verify-openidea-live.ps1 -HostPath ../openidea
./scripts/build-openidea-release.ps1 -HostPath ../openidea
```

The existing host build/live scripts still default to `openidea-host` when `-HostPath` is omitted. The release script defaults to the new sibling checkout and requires its custom Tauri configuration. It builds an unsigned Windows NSIS installer for a separate application identity; it does not install it. The plugin remains a separate ZIP installed through Settings > Plugins > Install Plugin from Disk.

For native component tests in the sibling host, set the package location explicitly before running Cargo:

```powershell
$env:SPRING_DASHBOARD_PACKAGE = (Resolve-Path ./openidea-plugin/dist/spring-boot-dashboard).Path
cargo test --manifest-path ../openidea/Cargo.toml -p ide-plugin
```

## Functionality

- Apps: a compact module tree with host-detected Maven/Gradle Spring Boot launch targets, Run, Run with Profile, Stop and Show Console.
- Beans and Endpoint Mappings: discover common Spring annotations and literal request paths in Java source, grouped by module. Click an item to open its declaration without starting the app. Dynamic paths, composed annotations and inherited mappings are not fully resolved.
- Debug: delegates to openIDEA's Java debugger, including its existing JDTLS/classpath setup and Maven/Gradle debug-agent path. Breakpoints and variables remain in the host Debug tool window.
- Open in Browser: accepts an explicit HTTP(S) address; offers the detected server port when available.
- Live Data: takes an HTTP Actuator snapshot of Beans, Endpoints, Properties and JVM memory (`used`, `committed`, `max`). Expand nested data in the Spring Live Data tool window. Refresh the snapshot with Inspect Live Data.

Build-only candidates with no resolved main class are labelled **unresolved** and have no launch actions. Supply a Spring Boot main class or an explicit user run configuration in openIDEA. The dashboard does not interpret a Boot dependency as proof of a runnable application.

Profile overrides apply only to that launch and preserve saved configurations. A component reload clears its UI and pending operations; running processes remain accessible in the host Run/Debug tool windows. Project windows have separate contributions and session ownership.

## Build

Prerequisites: Windows/MSVC build tools for the host, Rust >= 1.96 with `wasm32-wasip2`, Node and pnpm (scripts use `npx pnpm@10`), JDK and Maven/Gradle for the relevant projects. The development environment used Rust 1.99.1 and JDK 25.

From the parent repository:

```powershell
rustup target add wasm32-wasip2
./scripts/build-openidea-plugin.ps1
./scripts/build-openidea-host.ps1
```

If using the task-local toolchain, the scripts find it under `.tools/`. The host script temporarily maps an unused `S:` drive when necessary to work around long MSVC include paths in `aws-lc-sys`, and removes the mapping afterwards. It does not patch dependency sources.

The host base commit and exported changes are in `../openidea-patches/`. To prepare a host checkout on another machine:

```powershell
git clone https://github.com/l0ng-ai/openidea.git openidea-host
git -C openidea-host checkout 002401e8a771714c5b2a6329f0378aedd5368297
git -C openidea-host apply --binary ../openidea-patches/spring-boot-dashboard.patch
cd openidea-host
npx --yes pnpm@10 install --frozen-lockfile --ignore-scripts
cd ..
./scripts/build-openidea-host.ps1
```

Start the modified host using its existing development launcher (`npx pnpm@10 dev:app` inside `openidea-host`), or a packaged executable built from it. The source checkout and its development application identity are separate from the installed openIDEA application.

## Install and use

1. In the modified host, use Settings > Plugins > Install Plugin from Disk.
2. Select `dist/spring-boot-dashboard.zip`, or `dist/spring-boot-dashboard/plugin.toml`.
3. Open and trust a Spring project. The dashboard loads automatically. The action **Spring Boot: Refresh Dashboard** is also available in Search Everywhere.
4. Use app row actions. Show Console opens the host's Run or Debug console.
5. For live data, choose Inspect Live Data, supply the Actuator base URL (including any custom management port/path), then an optional bearer token. A blank token uses anonymous access; Cancel makes no HTTP request.

The plugin needs `project-read`, `tree-ui`, `run-access`, `debug-access` and `live-access`. Permission checks and payload bounds are enforced in the native host.

## Actuator requirements and limitations

Expose only the endpoints required for your application. The local fixture uses:

```properties
management.endpoints.web.exposure.include=health,beans,mappings,env,metrics
management.endpoint.env.show-values=never
```

The host reads a fixed set of JSON endpoints: `beans`, `mappings`, `env`, and `metrics/jvm.memory.{used,committed,max}`. It verifies HTTPS using platform certificates, refuses redirects and URL credentials, limits each response to 2 MiB and each request to 5 seconds. Authorization tokens are not stored in plugin state, settings, HTTP history or error messages. Server-provided property masking is preserved.

HTTP failures and unavailable endpoints appear as errors in the relevant section. Basic authentication, client certificates, JMX, static Spring language-server navigation and continuous memory charts are not implemented. Remote JVMs require an explicitly reachable Actuator URL. Live snapshot rendering is bounded and may omit large/deep collections.

## Verification

```powershell
cargo test --manifest-path openidea-plugin/Cargo.toml --locked
cargo test --manifest-path openidea-host/Cargo.toml -p ide-plugin
cd openidea-host
npx pnpm@10 exec vitest run src/features/plugins
npx pnpm@10 exec tsc --noEmit
cd ..
./scripts/verify-openidea-live.ps1
```

Build the plugin package before running native component tests. The host tests load the actual new WASM and the checked-in old hello component, covering compatibility, request/reply routing, permission enforcement and lifecycle invalidation.

See `../docs/superpowers/plans/2026-11-03-openidea-dashboard-progress.md` for the current verification record. Unit/component coverage, transport verification and full desktop Run/Debug acceptance are reported separately.

## License

The plugin and retained VS Code extension use the parent repository's MIT license. openIDEA host changes are distributed under the host's Apache-2.0 license. The package includes the MIT license; the patch preserves existing upstream notices.
