# ui-runtime (`mbt-ui-runtime`)

Module `opraying/ui-runtime` (`supported_targets = "native+js"`): portable, zero-OS-FFI retained UI host & runtime layer shared by `opraying/ui-host`, `opraying/ui-native`, `opraying/devtools`, `opraying/ui-hermes`, `opraying/caps-hermes`, and target-neutral application packages.

## Layout

| Path | Role |
| --- | --- |
| `HostDriverCore/`, `UiHost/`, `HostGuestUi/`, `HostTesting/`, `HostSsr/` | Target-neutral retained host session, driver traits, guest bridge, testing mock, and SSR |
| `UiNative/`, `UiNativeReconciler/` | Layout & base view primitives DSL (`UiNative` — zero re-exported `UiKitComponents` facade; `UiNative/kit.mbt` removed in v12) and LIS keyed reconciler (`UiNativeReconciler`, incl. `dyn_attr` `ui_prop:*`/`ui_num:*`) |
| `UiKitHost/`, `UiKitGuest/`, `UiNativePlugins/` | Bare-`<Name>` component registry (80 specs), guest adapter, and multi-window plugin installer (`PluginBundle`) |
| `UiNativeTesting/`, `UiNativeSsr/`, `UiNativeCaps/` | Headless craft verification, SSR adapter, and capability session wiring |
| `scripts/` | `ci.sh` check and test gate for `native` and `js` |

## Invariants

- **Zero OS FFI & zero platform backends**: `moon.mod` must never import `objc2`, `jni`, `win32`, `linux`, `js`, `webgpu`, `webaudio`, `hermes`, `motion`, `ui-host`, or `ui-native`.
- **Both `native` and `js` targets**: Every package declares `supported_targets = "native+js"` and must pass `moon check --deny-warn` and `moon test` on both `native` and `js`.
- **Single-process checking & loop bans**: Run `moon check --deny-warn --target native` / `--target js` across packages in one command; never loop per-package `moon check` or delete caches blindly.
- **No machine-local paths or credentials**: Resolve tools via `PATH` and env vars.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R3 | Whole-module check | `moon check --deny-warn --target native && moon check --deny-warn --target js` | per-package loop |
| R4 | Unit tests | `moon test --target native && moon test --target js` | skipping `js` target |
| R6 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |

## Guardrails

- Keep `UiNative` decoupled from `UiHost` (use `HostDriverCore::DesignHub` / `UiHostCore` contracts).
- Keep `moon info` and `moon fmt` idempotent (`write-if-changed`).

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"`. Never leave in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene --clean`).
- **Temp files (`scratchpad/`)**: Put all agent temp files/logs in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`.
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.

## Development & Release Workflow

- **Daily loop**: Load workspace env -> edit -> `moon info` -> `moon check --deny-warn --target native && --target js` -> `moon test` (`native` + `js`) -> commit with Conventional Commits.
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually.
