# Structured video job

Use VIDEO.json only after interpreting the actual request and inspecting any existing project. It is a stable, machine-readable subset of BRIEF, not another interview or another storyboard. Example:

```json
{
  "kind": "product-motion",
  "operation": "create",
  "requested_backend": "auto",
  "existing_backend": null,
  "duration": 15,
  "deliverable": "mp4",
  "width": 1920,
  "height": 1080,
  "fps": 30,
  "audio_required": true,
  "react_required": false,
  "studio_required": false,
  "migrate": false
}
```

`requested_backend`: auto/hyperframes/onetake/remotion. `existing_backend` records the observed current engine. Set `migrate` only when the user actually authorized conversion. `kind: product-motion` permits short standalone onetake selection; other kinds default to HyperFrames. React need and timeline-editor need affect auto selection. Explicit backend still wins. `operation: preview` never renders; `render` authorizes the locally requested export. Width/height must be positive even integers, duration/fps finite and positive. Missing output dimensions/fps default to 1920×1080/30; duration must be known. Missing deliverable defaults to preview.

PowerShell example from the installed video-production directory

```powershell
$env:PYTHONUTF8='1'
$videoPython='python'
$videoJob=Join-Path (Get-Location) 'scripts/video_job.py'
& $videoPython $videoJob plan VIDEO.json
& $videoPython $videoJob inspect VIDEO.json final.mp4 --review REVIEW.json --out QUALITY.json
```

On another machine use any supported Python 3 interpreter plus installed FFmpeg/FFprobe. The helper does not need onetake libraries and does not invoke cloud services or arbitrary commands. The master renderer is invoked using its adapter. For a mixed HyperFrames and Remotion project, the backend field selects the master timeline. Document the per-shot handoff in the existing BRIEF using the [shared scene and timing integration](integrated-render.md).

REVIEW.json contains only domains actually inspected, for example:

```json
{
  "story": {"status": "pass", "evidence": "0–15s: actual observation after watching the complete cut"},
  "legibility": {"status": "pending", "evidence": ""}
}
```

This partial example intentionally cannot pass. Supply framing, motion and applicable audio observations after review. Metadata alone cannot prove any of these domains. Report quality as pending if the necessary visual/audio review tool is unavailable.
