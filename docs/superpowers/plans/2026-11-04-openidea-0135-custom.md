# OpenIDEA 0.1.35 Custom Host Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task by task. Steps use checkbox tracking. This document authorizes no implementation, commit, push or installation replacement on its own.

**Goal:** Port the existing dashboard host extensions to upstream v0.1.35 and deliver a verified Windows custom host plus the separately installable plugin ZIP.

**Architecture:** Reuse the existing bounded WIT request/reply and tree APIs. The WASM plugin retains Spring-specific behavior; native Rust and the existing workbench services own HTTP transport, launch resolution, Run/Debug and session lifecycle. Transfer the previous implementation with focused compatibility fixes rather than rebuilding it.

**Tech Stack:** Rust, Wasmtime, wasm32-wasip2, Tauri 2, React/TypeScript, Cargo, Vitest, pnpm and PowerShell.

**Spec:** `../specs/2026-11-04-openidea-0135-custom-design.md`, together with its referenced original design.

## Global constraints

- Host root H: `D:/nhphong/programs/springboot-dashboard/openidea`.
- Dashboard root D: `D:/nhphong/programs/springboot-dashboard/vscode-spring-boot-dashboard`.
- Pin base `eefe166cf73b23bafaddc72917b4fb8f7c76cfae`; create branch `codex/spring-dashboard-0135` only when execution is authorized.
- Keep API 0.1 components loadable; preserve the VS Code extension and old host checkout.
- Backend permission checks, project trust, ownership and workspace/window isolation remain mandatory.
- HTTP Actuator only; retain 5-second request and 2-MiB response limits and prevent credential retention.
- Generate H `src/bindings.ts`; do not hand-edit it. New visible strings belong in both en.json and zh.json.
- Proposed custom release identity: `OpenIDEA Spring Dashboard`, `ai.nhpo1995.openidea.spring-dashboard`, `0.1.35-spring.1`; official updater disabled for that edition.
- No commit, push, public release, replacement installation or stock settings migration without a separate user instruction.

## Review focus

- Windows paths containing spaces and build-tool wrappers resolve through existing host launch services (Task 2).
- Disabling/reloading or changing project during an async request rejects stale replies and removes UI without orphaning console access (Tasks 1 and 2).
- Multiple main classes, unresolved targets and explicit saved configurations retain distinct identities and launch semantics (Task 2).
- Cancelled authentication or failed Actuator endpoints cause no leaked token, fabricated data or unintended request (Tasks 1 and 3).
- A custom release cannot silently update to stock OpenIDEA or share the installed edition's settings/instance identity (Task 4).

## Task 1: Transfer the host contract and regenerate integration artifacts

**Files:** H `wit/plugin.wit`, `crates/ide-plugin/{Cargo.toml,src/lib.rs,src/manifest.rs,src/runtime.rs,src/types.rs,src/workbench.rs,src/live.rs,tests/dashboard.rs}`, `Cargo.lock`, `src-tauri/src/commands/{mod.rs,plugin.rs}`, `src/features/plugins/{bridge.ts,PluginsPage.tsx,workbench/*}`, `src/platform/locales/{actionTitles.test.ts,text/en.json,text/zh.json}`, generated `src/bindings.ts`.

**Interfaces:** Preserve the existing patch's `publish-tree`, `workbench-request` and `host-response` wire contract and the guest's existing exports. Preserve `PluginTreeAction`, `PluginTreeNode` and scoped async request/reply types; no contract redesign is needed for this migration.

- [ ] Verify clean H status and exact tag; create the named branch. Read the patch, source tests and current host contributor rules before transfer.
- [ ] Transfer reviewed patch paths excluding generated bindings and conflicting locale hunks. Do not copy unrelated old-host changes such as generated language parsers or theme documentation.
- [ ] Merge locale entries with the current catalogs and resolve action-title expectations. Generate bindings using `pnpm gen:bindings` in H after configuring the existing task-local Rust toolchain if necessary.
- [ ] Build the plugin component first using D `scripts/build-openidea-plugin.ps1`; component integration tests must load the rebuilt file, not a stale binary.
- [ ] Run in D: `cargo test --manifest-path openidea-plugin/Cargo.toml --locked`. Run in H: `cargo test -p ide-plugin`. Expect all non-ignored tests to pass, including legacy components, dashboard loading, denied permissions, bounded payloads and lifecycle invalidation. The real-server ignored test remains Task 3.
- [ ] If a migration regression occurs, add a reproducing failing test before the fix. Existing passing tests need not be rewritten simply to manufacture a red phase.

**Deliverable:** New host compiles through binding export and its plugin backend accepts both old components and the dashboard contract.

## Task 2: Verify workbench Run/Debug integration on the new host

**Files:** H `src/features/plugins/workbench/{adapter.ts,controller.ts,index.ts,launch.ts,TreeWindow.tsx,prompts.tsx}` and existing colocated tests. D `scripts/{build-openidea-host.ps1,verify-openidea-live.ps1}`, `openidea-plugin/README.md`.

**Interfaces:** Add `[string]$HostPath` to both scripts with their existing D `openidea-host` default. Resolve supplied paths before executing; live verification uses the selected host manifest when `-TestBinary` is absent. Retain existing parameters and fail on native command errors.

- [ ] Before modifying scripts, capture their current default host path and a minimal reproduction of why the new sibling checkout is otherwise ignored.
- [ ] Add `-HostPath` without changing the plugin build location or sharing Cargo output. Validate missing paths with an explicit error; verify existing no-argument usage retains its original host.
- [ ] Run in H: `pnpm exec vitest run src/features/plugins src/platform/locales/actionTitles.test.ts`; `pnpm typecheck`; `pnpm lint`; `pnpm format:check`; `pnpm knip`. Verify both locale catalogs through the host's catalog tests.
- [ ] Keep existing regressions for profile cloning, session ownership, project changes, reload disposal, multiple apps, unresolved targets and Windows wrappers. Add a focused test first for any newly observed gap rather than duplicating existing coverage.
- [ ] Run D `scripts/build-openidea-host.ps1 -HostPath H` using the actual absolute path. Start only this host through its development wrapper and read its reported Tauri bridge port.
- [ ] Follow H `.agents/skills/verify/SKILL.md` for runtime evidence. Install the rebuilt ZIP; exercise Maven/Gradle discovery, Run, profile, console and Stop. Exercise Maven Debug through breakpoint, continue and termination. Include a workspace path with spaces and app reload/project-switch checks.
- [ ] Run required host CI checks for affected code before delivery: `cargo fmt --all --check`, `cargo clippy --workspace --all-targets -- -D warnings`, `cargo nextest run --workspace` (or workspace Cargo tests if nextest is unavailable), `pnpm test`, `pnpm build`, and relevant Playwright UI flows. Run heavy Rust commands sequentially; record prerequisites or unrelated failures explicitly.

**Deliverable:** Fresh unit/build and desktop evidence for the migrated Run/Debug integration; no acceptance claim based solely on the old ledger.

## Task 3: Verify live transport and snapshot lifecycle

**Files:** H `crates/ide-plugin/src/live.rs`, `src/features/plugins/workbench/{adapter.ts,controller.ts,prompts.tsx}` and their tests if fixes are necessary. D `scripts/verify-openidea-live.ps1`, existing Maven/Gradle fixtures and a new migration progress ledger.

**Interfaces:** Preserve the existing inspect command, allowed Actuator endpoint set and per-request bearer prompt. Keep tokens outside plugin state, output logs and evidence.

- [ ] Run D `scripts/verify-openidea-live.ps1 -HostPath H` against the actual new host. Expect real beans, mappings, properties and JVM memory assertions to pass; identify the tested Spring version from the fixture.
- [ ] In the new desktop host, inspect the fixture and capture Beans, Endpoints, Properties and Memory snapshots with sensitive data excluded.
- [ ] Exercise prompt cancellation, unavailable endpoint, bearer authentication failure and server masking. Verify request/response bounds through backend tests and add a failing regression first for any discovered defect.
- [ ] Confirm a live request finishing after reload/project switch cannot repopulate disposed UI and cannot retain authentication state.
- [ ] Record passing automated transport checks separately from desktop rendering checks. Stop only fixture/dev processes started for this execution.

**Deliverable:** Real-server and desktop evidence for all four live sections and explicit failure/cancellation behavior.

## Task 4: Package a separately installable Windows custom edition

**Files:** Create H `src-tauri/tauri.spring-dashboard.conf.json`; modify custom-release updater integration at the existing registration/check sites found by `rg -n 'updater|checkForUpdates|check_for_updates' src src-tauri`. Create D `scripts/build-openidea-release.ps1`; update D `openidea-plugin/README.md`.

**Interfaces:** Release script accepts `-HostPath`, uses the existing toolchain discovery, builds a release NSIS package with the custom config and emits artifact paths plus SHA-256 hashes. Custom config overrides product name, identifier and version with spec values and disables updater artifact generation. Update checks and startup registration must also be disabled for custom builds using an explicit build marker/configuration supported by both native/frontend paths.

- [ ] Inspect current updater/startup/single-instance paths and Windows bundle naming; verify the proposed identity and version are accepted by the actual Tauri/NSIS tooling before a full build.
- [ ] Add a failing regression that a custom build cannot call the official updater endpoint while a stock build retains its existing behavior. Implement the minimal custom-build guard and verify every user-triggered/startup update entry point.
- [ ] Keep custom configuration out of upstream defaults where possible; do not ship an upstream updater public key/endpoint as an active custom release channel.
- [ ] Build with H `pnpm tauri build --bundles nsis --config src-tauri/tauri.spring-dashboard.conf.json` via the release script. Do not invent signing credentials; report the installer as unsigned.
- [ ] Inspect resulting package metadata and run the release application in an isolated location. Verify distinct application identity/data location and install the dashboard ZIP; repeat a launch/stop, debugger and live snapshot smoke check on the packaged executable.
- [ ] Do not silently install over the user's existing application. If an isolated packaged run is unavailable, retain packaged runtime acceptance as outstanding and identify the exact blocker.

**Deliverable:** Windows installer, plugin ZIP, hashes, install instructions and separate packaged-runtime verification status.

## Task 5: Export reproducible source changes and final evidence

**Files:** Create D `openidea-patches/v0.1.35/{base-commit.txt,spring-boot-dashboard.patch,README.md}` and `docs/superpowers/plans/2026-11-04-openidea-0135-custom-progress.md`; update plugin README with the new source/build flow.

- [ ] Export only reviewed target-host modifications including new files, preserving the previous patch and base record. Ensure the custom configuration and updater guard are included.
- [ ] In a pristine temporary checkout at `eefe166cf73b23bafaddc72917b4fb8f7c76cfae`, run `git apply --check` on the new patch. Do not delete or reset either working repository to perform this check.
- [ ] Document prerequisite versions, exact base/branch, host path parameters, plugin build/install and custom release packaging commands. Distinguish custom APIs from stock v0.1.35 compatibility.
- [ ] Review final diffs for unrelated changes, generated file consistency, license notices and secrets. Record commands, pass/fail results, artifact hashes, desktop evidence and outstanding limits in the new ledger.
- [ ] Deliver links to installer, ZIP, patch and evidence. No commit/push/publication or installation replacement is part of this task.

**Completion rule:** All declared acceptance checks require current evidence. A missing installer, unverified packaged runtime or failed required check remains outstanding rather than being described as complete.
