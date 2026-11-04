# openIDEA Spring Boot Dashboard Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task by task. No commits or publishing are authorized.

**Goal:** Extend openIDEA and deliver an installable Spring Boot Dashboard plugin with app lifecycle, debugging and live inspection.

**Architecture:** A WASM plugin submits bounded, permission-checked workbench requests. The host executes requests asynchronously using existing run/debug services and renders declarative trees; replies return through a registered plugin command. HTTP inspection stays in the native host.

**Tech Stack:** Rust/WASM, Wasmtime, React/TypeScript, Vitest, Cargo.

**Spec:** ../specs/2026-11-03-openidea-dashboard-design.md

## Global constraints

- Keep API 0.1 components loadable and preserve the VS Code implementation.
- Scope contributions and requests to plugin, project and window; retain existing project trust enforcement.
- Use existing run discovery, launch resolution, console and debugger.
- Do not commit, push, publish or replace the installed application.
- Long-running work runs outside WASM calls; no arbitrary guest shell or network access.

## Review focus

- Project switch during a request: discard late results and contributions.
- Stop request for another plugin's session: reject without affecting it.
- Reload/disable: remove UI and subscriptions while keeping runs accessible in host UI.
- Invalid profile or URL: reject invalid values and preserve saved launch configurations.
- Unavailable/secured Actuator: show explicit errors without fabricating runtime data.

## Task 1: Workbench contract and compatibility

Files: host `wit/plugin.wit`, `crates/ide-plugin/src/{workbench,manifest,runtime,types,lib}.rs`, `crates/ide-plugin/tests/host.rs`.

Interface: `workbench-request(operation, request-id, payload)` and `publish-tree(id,title,json)`; async replies invoke `host-response`. Add only imports; guest exports remain unchanged so older components can still instantiate.

- [ ] Add failing validation tests for payload limits, operations, permissions and tree command references.
- [ ] Add typed requests/events and host imports, enforcing permission and invocation scope before event delivery.
- [ ] Test existing hello component and new plugin component against the extended linker.

## Task 2: Host workbench integration (M1 and M2)

Files: host `src/features/plugins/workbench/{controller,adapter,TreeWindow}.ts[x]`, focused tests, `bridge.ts`, generated bindings.

Interface: controller takes a scoped request and a dependency port for targets/start/stop/debug/console/profile/URL; replies contain requestId, workspace, data or error. Tree contributions use registered plugin commands only.

- [ ] Write failing behavioral tests for target listing, profile cloning, ownership, stale responses and disposal.
- [ ] Implement asynchronous controller using existing run services and run.debugConfig flow.
- [ ] Register declarative tree windows; serialize refresh requests, clean up on project/plugin lifecycle changes.
- [ ] Run focused Vitest checks and TypeScript validation.

## Task 3: WASM Dashboard plugin

Files: `openidea-plugin/{Cargo.toml,plugin.toml,src/lib.rs,wit/plugin.wit}`, build/package scripts, README.

Interface: commands refresh/run/stop/profile/debug/console/open/inspect and host-response. Refresh requests a host target/session snapshot; replies produce Apps and live detail trees.

- [ ] Write failing Rust tests for command payloads, app identity/status and tree actions.
- [ ] Implement plugin and bounded request/reply serialization. Build for wasm32-wasip2.
- [ ] Package manifest and component for Install Plugin from Disk.

## Task 4: Live inspection (M3)

Files: host `crates/ide-plugin/src/live.rs`, native plugin command integration, controller/adapter and plugin details.

Interface: inspect app-owned session via configured HTTP Actuator base URL; endpoint allowlist beans/mappings/env/metrics. Credentials are supplied per request through a host prompt, kept out of plugin state and logs. Initial supported transport is HTTP Actuator, with explicit authentication/error behavior; JMX is deferred and reported as unsupported.

- [ ] Add tests for endpoint allowlist, URL scheme, response limits, HTTP errors and metric extraction.
- [ ] Implement bounded native requests, auth cancellation and tree rendering for live data.
- [ ] Test a running Spring Boot fixture; distinguish tested HTTP versions from unsupported JMX/static navigation.

## Task 5: Verification and delivery

Files: `openidea-patches/`, plugin README, this plan and execution ledger.

- [ ] Run plugin/backend/frontend tests, compatibility checks, host build and WASM build.
- [ ] Exercise Maven and Gradle launch/profile/stop, debugger breakpoint and live endpoints where tooling permits.
- [ ] Export host patch against the pinned base commit and reproducible apply/build instructions.
- [ ] Request a fresh whole-change review, resolve material findings, record exact verification and remaining limitations.
