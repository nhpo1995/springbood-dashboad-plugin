# Spring Boot Dashboard for openIDEA

Status: approved by the user on 2026-11-03; implementation and verification recorded in the execution ledger.

## Intent and agreed direction

Port the Spring Boot Dashboard experience to openIDEA. The user selected extending openIDEA's plugin API and implementing the dashboard as a plugin. Keeping the existing VS Code implementation usable is an implementation choice proposed here.

Reference host: l0ng-ai/openidea, inspected commit `002401e8a771714c5b2a6329f0378aedd5368297`.
An inspection-only checkout is in `%TEMP%/spring-dashboard-openidea-source`; this is not the delivery location.

## Approaches

1. Use the current plugin API unchanged: installable on the existing host, but cannot implement dashboard UI, process management or live connectivity. Rejected for insufficient functionality.
2. Extend the host API and deliver a WASM plugin: selected by the user. Reuse the host's existing Spring Boot launch configuration, profiles, console and Java debugging rather than introducing a separate launcher.

## Delivery sequence

The following milestones were approved as the implementation sequence:

- M1: discover and display Spring Boot applications; Run, Stop, select active profiles, and open the existing Run console. Support Maven and Gradle modules, including multiple applications in a workspace.
- M2: Debug through the host's Java debugger; open the application URL, with explicit configuration when the address cannot be inferred reliably.
- M3: live Beans, Endpoints, Properties and Memory, with a host-mediated transport and defined authentication. Preserve static versus runtime information distinctions.

M1 must work as a real installable plugin on a locally built modified host. A notification-only or hard-coded demonstration is not completion. Later milestones remain part of the overall objective; M1 is the first reviewable increment.

## Existing integration points

- `wit/plugin.wit`: current plugin world and host imports.
- `crates/ide-plugin/src/{manifest,runtime,types}.rs`: permissions, WASM hosting, UI event protocol and invocation context.
- `src/features/plugins/{bridge,backend,store}.ts`: actions and host-to-workbench events.
- `src/features/run/jvmTypes.ts`: built-in `spring-boot` configuration and active profiles.
- `src/features/run/store.ts`: preparation, starting, state and console sessions.
- `src/features/debugger/launch.ts`: existing debugging launch path; exact integration contract to be established before M2.
- `src/workbench/contributions`: existing workbench registries for tool windows and related services.

## Architecture

The plugin owns Spring-specific presentation, grouping and commands. openIDEA owns project access, launch resolution, process/session lifecycle, console rendering and debugging. The host API exposes typed capabilities rather than unrestricted shell execution or arbitrary frontend JavaScript.

### Discovery

Reuse the host run-configuration discovery in `crates/ide-run/src/detect.rs`, including its Spring Boot entry point and Maven/Gradle detection. Expose eligible targets through the plugin API; do not add a second project scanner or a general directory listing API for M1. Read profile files through scoped host metadata when needed. Dependency presence alone is not proof that a module is runnable. Show candidates requiring an explicit main class or run configuration as unresolved instead of claiming they can run. Exclude test source entry points by default. Preserve explicit user configurations.

Each app has a stable identity derived from workspace, module path and entry point/configuration. Distinct main classes in one module remain distinct launch targets. Maven and Gradle wrappers and the configured JDK/classpath are resolved by the existing host launch machinery.

### Dashboard UI

Add a declarative tree tool-window contribution usable by plugins, with text labels, status, selection and command actions. Nodes refer to registered plugin commands, and action arguments are validated on both sides. The plugin publishes bounded snapshots; the host renders its own components. No arbitrary HTML or script injection.

M1 shows application name, module, run status, Run, Stop, profile selection and Show Console. Profile selection uses a host-owned input/selection control. Profiles and arguments modify a copy of the configuration for that invocation; they do not silently overwrite saved settings.

### Run sessions and asynchronous work

Expose operations to list eligible launch targets, request launch, stop a plugin-owned run and focus its console. Return request/session identifiers immediately; launching and project resolution may exceed the WASM call deadline and must execute outside the plugin store lock. Provide bounded polling of request/session status in M1; host-driven changes trigger short, serialized plugin refresh calls. Do not stream process output through WASM: reuse the Run console.

Plugin UI and sessions are scoped by plugin identity, workspace and invoking window. Closing a window or unloading a plugin removes its UI and subscriptions; running applications remain visible and stoppable in the host Run UI. Stops only target sessions owned by this plugin. Invalid identifiers, closed workspaces and expired requests return explicit errors. Normal launch failures do not trap or disable the plugin.

### API compatibility and permissions

Keep existing API 0.1 plugins loadable. Implement new imports in a separately versioned interface/world or another explicitly compatible component-linking arrangement, verified with the checked-in hello component. Do not simply rename the sole supported world and break existing plugins. Record the chosen mechanism in implementation documentation.

Proposed permissions: project-read, tool-window contribution, run access and debug access. Final names are the implementer's choice. Enforce permissions in the backend; manifest declarations alone are insufficient. Run requests reference validated host launch configurations scoped to the project. No raw shell command string is accepted from a dashboard node.

M3 requires a separate, reviewed transport contract for HTTP/JMX, credentials, polling and resource limits. Do not grant broad network access to the WASM sandbox as an incidental M1 change.

## Deliverables and locations

Proposed location for the editable host checkout: `openidea-host/` inside this workspace, ignored by the parent repository and maintained as its own Git repository. Deliver reviewable host changes in that checkout, plus an exportable patch referencing its base commit.

Proposed plugin location: `openidea-plugin/`, with Rust source, pinned WIT contract, manifest, build instructions, tests, license attribution and installation package. Keep existing VS Code files intact. Do not commit, push, publish or replace the installed openIDEA application without an explicit request.

## Verification and acceptance

- Backend tests: denied permissions, path traversal, ownership checks, isolation between workspaces, missing targets and API 0.1 compatibility.
- Plugin tests: module/app identities, multiple modules and entry points, unresolved candidates, profile overrides and lifecycle transitions.
- Frontend tests: contribution rendering/removal, command dispatch, asynchronous status updates and console focus.
- Build the host and WASM component with available tooling; report any missing toolchain or build blocker explicitly.
- Manual integration on a fixture Spring app: install plugin, discover, run with profile, observe console, stop, restart and unload/reload without duplicate UI or orphaned subscriptions. Cover Maven and Gradle fixtures before claiming both supported.
- Debug acceptance in M2: attach/launch, breakpoint hit, continue and terminate using the existing host integration.
- Live data acceptance in M3: verify against a running application and report unsupported versions or unavailable data explicitly.

Passing static/unit tests alone is not proof of runtime integration. Report each completed milestone with its actual evidence.

## Toolchain observations

Node, Java and Maven are available. Cargo, rustup and pnpm were not found on PATH, and the standard user Cargo binary directory does not contain Cargo or rustup. Verify alternate installations before installing prerequisites. The inspected host declares Rust 1.96 as its minimum. Toolchain availability is a build prerequisite, not evidence that the port has been built.

## Decisions left to implementation

Use Rust/WASM for the plugin and Rust plus the existing TypeScript frontend for host changes. Reuse host workbench and launch services. Set bounded payload sizes, identifier formats and refresh cadence after inspecting existing conventions. Update this design if a discovery or component-linking constraint materially changes scope.

