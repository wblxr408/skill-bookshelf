# Remotion adapter

For shared React scenes and HyperFrames footage in the same production, use the [shared scene and timing integration](integrated-render.md).

When available, find remotion-best-practices in the installed skills directory. Read its `remotion-markup/REFERENCE.md` before editing React, `remotion-create/REFERENCE.md` only for a genuinely new project, `remotion-studio/REFERENCE.md` for preview, or `remotion-render/REFERENCE.md` for export. Captions, maps, media and SaaS guides remain on demand.

Continue the existing React project and its lockfile/version. Derive visuals from `useCurrentFrame()`, `useVideoConfig().fps` and pure calculations. A beat table's seconds become `round(seconds * fps)` at sequence boundaries; avoid repeated rounding that accumulates drift. Share layout/motion functions only when their interface and license permit; never embed a HyperFrames player to implement a React scene.

Use Remotion's own media/image/font readiness mechanisms and `<Sequence>` timing. Content in nested sequences uses local frames; map to absolute time deliberately when calling a shared function. Keep native video/voice offsets aligned with the same beat table. Use the project runner to preview the real composition; don't create a second HTML preview as another source of truth.

For requested MP4 output, use the project's pinned CLI, e.g. `npx.cmd remotion render <entry> <composition-id> final.mp4`. Set composition dimensions/fps/duration to VIDEO.json; choose the documented codec/quality settings for the installed version. Do not insert another render-approval round for an already requested export. Use project-required build/type/lint checks, and only functional cases authorized for the active change; imported regression or shallow checks do not override user rules.

Read current official docs for an unfamiliar API: https://www.remotion.dev/docs/ . Parameterized layouts and Player reuse stay native React features, while the shared creative and acceptance layers come from this skill.
