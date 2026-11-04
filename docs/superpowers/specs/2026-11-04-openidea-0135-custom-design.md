# OpenIDEA 0.1.35 custom host: design addendum

Status: design and implementation plan approved by the user on 2026-11-04; implementation in progress. See the matching migration progress ledger for current verification.

## Intent and existing agreement

Deliver the existing Spring Boot Dashboard WASM plugin on a custom host based on the exact upstream v0.1.35 release. Preserve the architecture and functional scope in `2026-11-03-openidea-dashboard-design.md`: the plugin owns Spring presentation; the host owns discovery, Run/Debug sessions, consoles and bounded HTTP Actuator transport.

The selected approach is extending the host API and keeping the dashboard packaged as a separate plugin ZIP. Directly embedding the dashboard in the host was considered but would require reworking the plugin and would couple its releases to the fork. Using the unmodified v0.1.35 API cannot satisfy the existing plugin contract.

## Verified baseline

- Target checkout: `D:/nhphong/programs/springboot-dashboard/openidea`.
- Exact base: `v0.1.35`, commit `eefe166cf73b23bafaddc72917b4fb8f7c76cfae`.
- The checkout is clean and detached at the tag as inspected on 2026-11-04.
- `origin` is `https://github.com/nhpo1995/openidea.git`; the tag was fetched from upstream `https://github.com/l0ng-ai/openidea.git`.
- Previous implementation: `../vscode-spring-boot-dashboard/openidea-host`, based on `002401e8a771714c5b2a6329f0378aedd5368297`; exported patch is `openidea-patches/spring-boot-dashboard.patch` in the dashboard repository.
- Read-only patch checking on v0.1.35 failed at `src/bindings.ts` and `src/platform/locales/text/zh.json`. This is an applicability result, not proof of build or runtime compatibility.
- The previous execution ledger records tests on the older host; all acceptance claims for this new host require fresh evidence.

## Scope and boundaries

Retain app discovery for Maven/Gradle, unresolved target display, Run/Stop, invocation-only profiles, console focus, Java Debug, browser opening and Actuator Beans/Endpoints/Properties/Memory snapshots. Preserve existing API 0.1 components, project trust, permission checks, ownership checks and window/workspace isolation.

Retain `project-read`, `tree-ui`, `run-access`, `debug-access`, `live-access` and the existing compatible WIT extension unless a reproduced incompatibility requires an explicit design change. Do not replace the launcher, debugger or project scanner. Existing Actuator bounds remain: HTTP(S), no redirects or URL credentials, 5 seconds per request, 2 MiB per response, per-request optional bearer token and no token retention.

JMX, continuous charts, static Spring navigation, Basic authentication and client certificates remain outside this migration. Preserve the VS Code extension and the old host checkout as reference material.

## Migration and delivery decisions

Use a new `codex/spring-dashboard-0135` branch in the newly cloned target checkout when execution starts. Do not move `main` or the release tag. Transfer only reviewed dashboard changes; regenerate `src/bindings.ts` using the host's binding exporter rather than editing generated code. Merge locale changes and ensure new user-visible strings are represented in both English and Chinese catalogs.

Adapt the dashboard's host build and live-verification scripts to accept `-HostPath`, retaining their existing default for compatibility. Build in the selected checkout's own Cargo target directory. Reuse available toolchains only after checking them; do not reinstall prerequisites unnecessarily.

Proposed delivery choice: a separately installable Windows custom edition, using product name `OpenIDEA Spring Dashboard`, identifier `ai.nhpo1995.openidea.spring-dashboard`, version `0.1.35-spring.1`. The base remains the exact release commit. Disable official updater integration in custom release artifacts so it cannot replace the extended host with an incompatible stock release. Verify all update entry points; merely hiding an update button is insufficient. Keep this packaging override separate from upstream base configuration where possible. These names are implementation proposals, not user-specified branding.

Build a local unsigned NSIS installer and plugin ZIP with SHA-256 hashes and installation instructions. No signing key is assumed; no public release, push or replacement of the installed application is authorized by this plan. The custom edition has its own application data identity; do not migrate stock user settings implicitly.

## Acceptance and evidence

1. Old API 0.1 hello/misbehave components and the rebuilt dashboard component load in the new host; permission/ownership/lifecycle regressions pass.
2. Maven and Gradle fixtures launch, show console, stop and run with the requested profile without changing saved configurations.
3. Maven Java Debug hits a breakpoint, continues and terminates. Report Gradle Debug separately if exercised; do not imply coverage from Run acceptance.
4. Real HTTP Actuator snapshots render all four sections; cancellation, secured/unavailable endpoints and masking behave as specified.
5. Reload/disable and project/window changes remove contributions and reject stale operations while existing runs remain manageable in host UI.
6. The release installer is produced and the packaged application is exercised in an isolated location. Build success, dev runtime acceptance and packaged runtime acceptance are separate evidence categories.
7. Exported migration patch applies to pristine `eefe166cf73b23bafaddc72917b4fb8f7c76cfae`; source instructions reproduce the host and plugin packages.

No completion claim may substitute older ledger evidence for a new check. Any unavailable desktop verification or packaging prerequisite must remain an explicit outstanding item.
