# RTK command-output compression

RTK OSS **1.3.0** is installed in `.tools/rtk/rtk.exe` from the [official repository release](https://github.com/rtk-ai/rtk/releases/tag/v1.3.0). Its archive and executable checksums are pinned in `rtk-tool.json`. Restore it with `python scripts/setup_rtk.py` if needed.

Use the project launcher:

```powershell
python scripts/rtk.py git status
python scripts/rtk.py rg Dodge src
python scripts/rtk.py test python scripts/check.py
python scripts/rtk.py gain --project
python scripts/rtk.py bypass git diff
```

RTK condenses supported command output before the assistant reads it. Project guidance in `AGENTS.md` prefers it for suitable commands; no global installation, automatic hook, API proxy or paid model pipeline was enabled. History/recovery paths stay under ignored `.tools/rtk`, and the launcher disables telemetry. Full output remains available by rerunning suitable commands with `bypass`; `recall` is available when RTK records an entry.

The initial three-command smoke sample (Git status, RiftHarvest checks, intentional failure probe) recorded **1,309 estimated input tokens → 120 output tokens**, or **90.8% less command-output context**. All 79 gameplay assertions and build checks passed. The intentional failure remained visible and exit code 7 was preserved. The sample is small; these are RTK estimates, not billing measurements or a promise of 90.8% lower total usage. Conversation, reasoning, images, connected-app and other tool context are outside this shell-output sample.

Graphify helps choose relevant code; RTK shortens verbose command results. Use full source and diagnostics whenever the condensed result is insufficient.
