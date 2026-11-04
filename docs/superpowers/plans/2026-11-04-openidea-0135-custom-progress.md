# SDD ledger — plan: docs/superpowers/plans/2026-11-04-openidea-0135-custom.md

User approved design and plan and instructed proceeding on 2026-11-04.
Execution: inline; no commits, push, public release or installed-app replacement.
Base: eefe166cf73b23bafaddc72917b4fb8f7c76cfae; branch codex/spring-dashboard-0135.
Ruling: Use the approved sibling checkout as isolation rather than create another worktree; preserve old host and main.
Ruling: Keep this durable ledger instead of shell-only SDD helpers; Windows PowerShell is the active execution environment and the plan forbids automatic commits.
Pre-flight Task 1 -> Task 2: wire contract and generated bindings preserved; host path parameter needed for sibling checkout.
Pre-flight Task 2 -> Task 3: live script consumes HostPath; guest package path must be explicitly provided for integration tests in the new directory layout.
Pre-flight Task 2/3 -> Task 4: release smoke checks require a separate build with custom identity and updates disabled.
Pre-flight Task 4 -> Task 5: export includes custom config and all updater guards; preserve old patch.
Task 1: in progress; baseline dependency setup and tests pending.
Baseline frontend: 2 files / 22 tests passed on stock v0.1.35.
Plugin rebuild: wasm32-wasip2 package built; 4/4 Rust unit tests passed.
Task 2 script progress: HostPath added to build and live scripts; explicit invalid host rejected and both parameters verified.
Ruling: v0.1.35 has no locales/text/en.json; English source literals are the English catalog and text/zh.json supplies translations, as documented in i18n.ts. Preserve this established convention rather than add an unused English text catalog.
Task 4 RED prepared: native update-policy tests include a custom config with both stock and environment endpoint overrides; initial extracted stock behavior remains unchanged until the failing test is observed.
Baseline backend: stock ide-plugin unit/integration tests passed (see .tools/0135-baseline-rust.log); 22 integration tests, including ZIP install and legacy components.
Task 1 transfer: old patch applied excluding bindings and locale hunks; six Chinese source-text translations merged into the current catalog.
Task 4 RED run: initial updater policy tests compiling with the newly migrated host. No custom guard implemented yet.
Task 2 focused frontend: 8 files / 45 tests passed, including source-text/action catalogs and migrated workbench tests.
Lint: exit 0 with existing warnings outside dashboard files (full output .tools/0135-lint.log).
Ruling: clone core.autocrlf=true converted nearly all source to CRLF and caused global formatter failure. Verified unchanged updates.tsx fails with CRLF and passes after LF normalization. Set core.autocrlf=false/core.eol=lf locally in the new host and normalized UTF-8 working-copy newlines; tracked diff still contains only intended migration files, not a repository-wide format rewrite.
Format issue resolved without changing tracked instructions: Git stores CLAUDE.md as mode 120000 (symlink to AGENTS.md) but Windows clone had materialized a 9-byte ordinary file. Restored the actual symlink and set core.symlinks=true locally. Full pnpm format:check now passes; pnpm knip passes. Formatted migrated controller.ts only.
Task 2 full frontend suite started with 4 workers and 20-second test/hook limits while Rust host compilation continues.
Ruling: the imported old patch violated the target AGENTS.md rule against cross-feature imports. Added a workbench Run service registered by features/run; plugins consume it and the existing useDebugRunSessions contribution instead of importing Run/Debugger stores. This is a scoped adapter refactor, not a new launch implementation.
Task 2 service regression RED observed: full controller launch through the provided Run service failed with 'Spring Boot launch target is unavailable' before wiring; implemented the service bridge and re-ran the test. New test follows launch -> running snapshot -> stop -> finished snapshot and preserves original config identity.
Task 2 service regression GREEN: 1/1 behavioral controller/adapter launch-state-stop test passed (12.09 seconds). Full suite was already running before this refactor; rerun affected feature coverage after bindings export and use a final full run for final evidence.
Full frontend migration run: 516 files / 5662 tests passed in 473.61 seconds; started before Run-service refactor. Follow-up affected run/debugger/plugins/workbench suite running against the new service wiring. JSDOM canvas warnings are present in upstream tests.
Git normalization verification: clean blobs were byte-identical to index/HEAD, but stat cache still reported them modified; refreshed only paths whose SHA-1 blob hash matched the existing index. No changed content was staged (git diff --cached empty). Restored all three tracked symlinks; current status lists only intended migration files.
Task 2 activation regression RED observed in existing plugins.test.tsx: startWorkbenchBridge unconditionally required Run service, breaking standalone activation of legacy plugins. Changed only the activation subscription to use maybeRunWorkbenchService; operation paths still require the service explicitly. Re-running legacy activation and the launch-state-stop regression.
Activation regression GREEN: 2 files / 19 tests passed after optional activation subscription fix. First affected-suite run had 980 passes and the single legacy activation failure that was reproduced and fixed.
Browser E2E uses installed Microsoft Edge via an ignored scratch Playwright config, with the repo's original services tests and plain-browser memory backends; it is not native desktop acceptance. First attempt could not start Vite because pnpm is not on PATH; scratch config now launches the installed Vite via node directly.
Browser Services E2E: 2/2 tests passed in Microsoft Edge (25.9 seconds), using existing plain-browser/memory backend tests.
Task 3 coverage gap found: existing transport test covered redirects and bearer forwarding but did not actually assert the 2-MiB limit or 401 behavior. Added real local HTTP fixture tests for every snapshot section exceeding the limit and unauthorized responses without token retention. These characterize existing behavior; no production transport change was made.
Task 3 prompt regression RED -> GREEN: replacing an open Actuator prompt preserved the previous input token due to React reusing Form state. Added a per-request identity (no secret in store) and key the form by it. Test verifies old request resolves null, new input is empty, cancellation removes the field. Also added pending live-reply discard checks for reload and project switch; 2 files / 15 tests passed.
Task 4 updater RED observed after first cold full native test build (17m22s): stock policy passed but custom config still enabled stock endpoints. Implemented custom config marker guard in shared native policy, all check/install paths use it, updater plugin registration is skipped for custom configs. Config removes upstream updater metadata and disables updater-artifact generation; custom BuildInfo now uses the Tauri package version rather than the workspace version.
Final full frontend suite restarted after the service/activation/auth fixes; this is the authoritative frontend verification run for current behavior.
Updater GREEN: both native update-policy tests passed; stock endpoint behavior preserved, custom config and environment overrides disabled. Native rebuild completed in 1m22s after the cold cache was populated.
Task 1 extended ide-plugin backend/component tests now running with explicit SPRING_DASHBOARD_PACKAGE for the sibling checkout.
Moved existing auth-dialog padding into a CSS Module using --space-4 to comply with target styling rules; no layout value changed.
Task 1 backend GREEN: 17 native unit tests passed, 1 real-server test intentionally ignored, 4 actual dashboard WASM tests passed, 22 existing host integration tests passed including legacy component/ZIP support.
Full frontend GREEN before final-review fixes: 517 files / 5666 tests passed in 366.74 seconds.
Final review: no Critical or Minor findings; 3 Important findings: stale URL prompts can start side effects after reload; fully qualified saved Maven goals excluded; ambiguous detected build tasks marked runnable with multiple mains. All accepted for one test-first fix pass. Added reproductions plus a same-request-id-after-reload regression discovered while tracing lifecycle ownership.
Reviewer declined runtime/installer/bindings/patch verification because these are pending execution stages. Ruling: these remain mandatory acceptance work, not waived; complete them with current evidence before reporting completion.

Spring Dashboard source-navigation update
- Apps renders module labels and inline controls, with secondary actions in the row context menu. The native Run and Debug services are reused.
- The trusted workspace index and Java parser provide Beans and Endpoint Mappings without starting the application. This pass covers common annotations and literal paths. Dynamic paths, composed annotations, and inherited mappings are outside its current coverage.
- Desktop development verification on PFMIS opened core HealthController.java:23 for /health/check [GET], DashboardConstructionContractController.java:55 for /construction-contract-management/getdetail [POST], and AuditLogKafkaProducerConfig.java:32 for auditLogProducerFactory.
- Desktop row layout verification at 220 px panel width found the chevron, Spring icon and report label on the same vertical center. Plugin and source-text catalog tests passed, 57 total.
- The spring.2 NSIS installer is being built from the source including the row layout fix.
- The spring.2 Windows x64 NSIS build completed successfully. Installer SHA-256: 63BE3F68608942535F822EF6FEF52D9C62E9C951686DD35C5F06A3E0C1876A40. The release installer was built and verified as a file; PFMIS navigation and row checks ran on the development host.
