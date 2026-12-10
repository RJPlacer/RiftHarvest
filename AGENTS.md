# RiftHarvest development

The canonical project is `E:\RiftHarvest`. Keep original game source in `src/`, tests in `tests/`, and user-facing artifacts in `outputs/`. Portable development tools are ignored under `.tools/`.

For supported commands, prefer `python scripts/rtk.py` to reduce tool-output tokens:

- `python scripts/rtk.py git status`
- `python scripts/rtk.py git diff`
- `python scripts/rtk.py rg <pattern> src`
- `python scripts/rtk.py test python scripts/check.py`

Keep the full result when filtering would hide needed evidence. Use `python scripts/rtk.py bypass <command>` or `recall <id>` when required. Do not assume a shorter output means a successful command; check the exit status. RTK only reduces the command-output portion of context and its token counts are estimates.

Use `python scripts/graphify.py query "<question>"` for architecture orientation when helpful. Graphify's Luau extraction is partial; confirm relevant logic in source.

Validate game changes with `python scripts/check.py` (directly or through RTK). No game publishing, cloud-save enablement, purchases or remote pushes without the user's authorization. Never treat local/mocked tests as a complete Studio playthrough.

## Interior-first architecture

Follow [the interior-first design and acceptance standard](docs/INTERIOR_FIRST.md) for every accessible structure. Plan usable interior rooms, circulation, furniture and functional connections before exterior massing; never approve a decorative shell as a completed building.

## Purpose-driven architecture

Before constructing any structure, document its purpose, occupants, location rationale, circulation, support and room-to-exterior correspondence. Every architectural element must have a functional, structural, environmental or storytelling reason. Follow the B5.1 standard in `docs/INTERIOR_FIRST.md`; do not duplicate elements merely for symmetry. Preserve accepted exterior massing when improving interiors unless a functional conflict requires changes.

## Phase continuation and acceptance

Use [the development handoff](RIFTHARVEST_CODEX_HANDOFF.md) as the accepted history and roadmap. Verify the working tree and local dependencies before editing. Accepted phases may exist only in local files. Preserve accepted architecture, traversal, collision, lighting and mechanisms. Develop directly in Luau in a separate Rojo preview. Build intact, usable architecture before deriving ruins. Tie damage, exposed rooms, fallen material and vegetation to plausible causes and preserve functional routes and collision.

For Vaeltharyn, build the accepted C9 FortressWorld once at its fixed coordinates with the C9 preview's cold kit mappings. Keep the segmented meadow, underground volume and northern escape clear of city foundations and terrain. Rerun fortress probes in the city preview alongside city acceptance checks.

Format changed Luau to a stable result (up to six passes). Run the repository checks, targeted preview checks, Graphify and the separate Rojo build. Record actual results and flag the tests that still need Studio. A phase advances after the user's Studio inspection, including visual, traversal and multiplayer checks where relevant.
