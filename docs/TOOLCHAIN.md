# Windows tool verification — 6 December 2026

## Roblox Studio

Installed executable: `C:\Users\janic\AppData\Local\Roblox\Versions\version-7f4fdf0456f844a4\RobloxStudioBeta.exe`.
File version: **0.749.0.7491426**. Launched successfully and a Studio window was returned. Subsequent Computer Use was stopped with physical Escape; no chapter playthrough or sign-in state was verified. No Studio update/install is needed based on the installed executable. If Studio requests login when opening the chapter, sign in manually. Do not publish it publicly.

## Blender

Blender **5.3.0** verified by CLI; **4.2** installation folder also exists. Used 5.3 in background mode with a factory-startup scene, preserving interactive user scenes. Created six FBX modules, `.blend` source, manifest and a rendered preview; the preview was visually inspected. The optional Blender Bridge connector is signed in but rejects commands without an active trial/subscription. No purchase or trial was started; local Blender works independently.

## VS Code and Git

VS Code **1.149.0** and Git **2.47.1.windows.1** verified. Installed extensions: `JohnnyMorganz.luau-lsp` **1.70.1**, `JohnnyMorganz.stylua` **1.7.2**, `Kampfkarren.selene-vscode` **1.5.1**, `evaera.vscode-rojo` **2.1.2**. Existing extensions/settings were preserved; project settings configure local binaries.

Initialized local Git in the existing RiftHarvest folder. Original simulator baseline commit: `f0f2cc7`. Commit identity uses a project-only local development name/email, not an invented user identity. No GitHub remote, login, push or public repository was created. GitHub is optional until a remote backup is requested.

## Rojo CLI and Studio plugin

Reused official portable **Rojo 7.7.1** from the prior workspace and copied it into project `.tools`. Built the new place and sourcemap. Ran `rojo plugin install`; verified `C:\Users\janic\AppData\Local\Roblox\Plugins\RojoManagedPlugin.rbxm` exists (504,236 bytes). CLI/plugin connection has not been exercised in Studio. Rojo's documented install command is at [Rojo installation](https://rojo.space/docs/v7/getting-started/installation/).

## Luau tooling

Reused Luau **0.749** CLI, analyzer and compiler from the previous workspace. Compiled all 12 chapter source files and ran the tests. Installed portable **luau-lsp 1.70.1** from its official release, plus its VS Code extension. Downloaded Roblox global definitions pinned to that release and used the Rojo sourcemap for whole-source API analysis. Source modules interacting with Roblox use nonstrict mode; pure shared modules use strict mode. Editor live diagnostics and plugin-based DataModel introspection remain unverified.

## StyLua, Selene and Rokit

Downloaded official portable binaries into project `.tools`: **StyLua 2.6.0**, **Selene 0.33.0**, **Rokit 1.2.0**. Each version command succeeded. StyLua formatting and Selene linting pass; Selene's generated Roblox standard library is committed for repeatable linting. Rokit is verified as an executable, and `rokit.toml` pins tool versions. A global Rokit/PATH bootstrap and `rokit install` were not needed or run. Use project-local binaries directly. No administrator system settings were changed.

## Manual work / remaining checks

- Studio solo/two-client/phone/controller playthrough and actual Rojo connection are pending after Computer Use was stopped.
- Roblox login is unverified. Any requested authentication must be completed by the user.
- Blender module import and scale/collision check in Studio are pending; exports require no further installation.
- Real cloud saves need a separately authorized private test experience; persistence remains disabled locally.
- No missing dependency currently blocks source editing, local checks or building the self-contained place.

Official sources: [Rojo](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1), [Luau](https://github.com/luau-lang/luau/releases/tag/0.749), [Rokit](https://github.com/rojo-rbx/rokit/releases/tag/v1.2.0), [StyLua](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0), [Selene](https://github.com/Kampfkarren/selene/releases/tag/0.33.0), [Luau language server](https://github.com/JohnnyMorganz/luau-lsp/releases/tag/1.70.1), [Roblox client/server security](https://create.roblox.com/docs/scripting/security/client-server-boundary).

## Current workspace and Graphify

Development moved to `C:\RiftHarvest`, with the portable tools and Git history preserved. All checks passed again from the new location. Graphify 0.9.127 is installed from the user-selected repository in `.tools/graphify-env`, with its source in `.tools/graphify-source`. Use `python scripts/graphify.py build` for a local code-only map; see `docs/GRAPHIFY.md` for pinned provenance and Luau limitations.
