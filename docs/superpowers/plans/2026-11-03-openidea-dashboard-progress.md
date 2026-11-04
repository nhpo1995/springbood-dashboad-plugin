# Execution ledger: 2026-11-03-openidea-dashboard.md

- Design approved by user on 2026-11-03.
- Ruling: execute inline without another approval round, because the user explicitly approved implementation after reviewing the staged design.
- Ruling: use the approved separate host checkout on feature/spring-dashboard as isolation; do not create another worktree or commit the parent's existing files.
- Base host commit: 002401e8a771714c5b2a6329f0378aedd5368297.
- Rust toolchain installation scoped to ignored .tools; host npm dependencies installed with scripts disabled.
- Tasks 1-4 implemented; host patch and plugin package exported in Task 5. Production host installer packaging remains outstanding.

## Verification on 2026-11-03

- Plugin: 4 Rust unit tests passed; wasm32-wasip2 release component built and packaged at `openidea-plugin/dist/spring-boot-dashboard.zip`.
- Host plugin crate: 15 unit tests, 4 actual WASM component tests and 22 existing host integration tests passed. The separately gated real-server test is normally ignored and was executed successfully against the Maven fixture.
- Native compatibility: old checked-in API 0.1 hello and misbehave components still load; legacy workspace-root return semantics preserved. New workbench IPC paths use IpcPath, and the new guest normalizes its workspace correlation keys.
- Frontend full suite: 508 files / 5588 tests passed with `--maxWorkers=4 --testTimeout=20000 --hookTimeout=20000`. Subsequently added Windows wrapper regression: 2 additional tests passed; TypeScript check passed after that fix. The entire suite was not repeated after the wrapper-only change.
- Frontend production assets built; native debug host built successfully. This executable is a development build, not an installer for the installed openIDEA application.
- Actual desktop smoke through the test host's local Tauri bridge: installed WASM plugin; discovered Maven and Gradle apps; Maven Run, Stop and Run with Profile (`dashboard-test`) verified; Gradle wrapper bootRun and Stop verified. HTTP `/hello` returned `dashboard-fixture` for both build-tool paths.
- Actual desktop Debug: installed managed JDTLS 1.63.0 and Microsoft java-debug 0.60.0 in the test environment, launched the Maven app, hit a breakpoint at DashboardApplication.java line 17, continued, received the expected HTTP response, and stopped the debug session.
- Actual desktop live inspection: Actuator snapshot rendered Beans, Endpoints, Properties and Memory in the Spring Live Data tool window; fixture name and jvm.memory.used were present.
- Independent reviewer found four lifecycle/discovery issues; regression fixes were reviewed and 14 focused tests passed. A subsequent Windows Gradle wrapper PATH issue was reproduced in the real host, fixed through explicit wrapper path resolution, and verified by a successful Gradle application run.
- Exported host patch applies cleanly to pristine base commit 002401e8a771714c5b2a6329f0378aedd5368297 (`git apply --check`).
- Test fixture processes, the copied development app and its Vite service were stopped. The installed executable at `C:/Program Files/OpenIDEA/openidea.exe` was inspected (version 0.1.34) and was not replaced.

## Installation readiness

The plugin ZIP can be installed in the modified development host. It cannot provide these features when installed alone into the unmodified openIDEA 0.1.34 currently on the machine. A normal update for that installation still requires a packaged production host build with the added APIs. No release installer, commit, push or installation replacement has been performed.

## Deliberate limits

Live transport is HTTP Actuator with optional bearer authentication and bounded snapshots. JMX, static Spring symbol navigation, Basic/client-certificate authentication and continuous memory charts are not implemented. Opening a system browser was not part of the desktop smoke test.
