# HyperFrames adapter

For React scene reuse or a handoff to Remotion in the same production, use the [shared scene and timing integration](integrated-render.md).

When installed, use the sibling hyperframes-core/SKILL.md for HTML and hyperframes-cli/SKILL.md for rendering. Follow the current brief and timing choices.

Keep root dimensions/duration, unique clip/media IDs, framework-owned media, finite paused timelines and correct sub-composition assembly. Seek events must recompute the requested time; an external animation loop must not advance render time. For `hf-seek`, read the installed adapter and runtime implementation before relying on an API. A custom pure-time function can be triggered by the event; that does not make onetake's media playback code safe inside HyperFrames.

For a browser preview `.mjs` that owns its animation loop, use [the verified Originkit keycap example](hyperframes-browser-modules.md) to connect it to the HyperFrames timeline. Load this route only when a project needs such a module.

Load `hyperframes-registry` only for a named reusable visual, `media-use` for acquisition/treatment, `hyperframes-audio` for placed-track mixing, or corresponding current references if the upstream layout has consolidated them. Reuse registry source in the current project. Do not install an entire optional workflow to add one transition.

Use the existing pinned project scripts. Run the applicable `hyperframes check` once after the whole cut is assembled, inspect its runtime/layout/motion/contrast observations and actual samples; zero sampled elements is not evidence of a clean layout. Do not prepend redundant lint when check already performs it. Avoid imported preview HTTP/startup probes or unrelated tests; judge preview by actual loaded video behavior. The user contract controls whether warnings are defects.

Preview with `npx.cmd hyperframes preview --background` when needed; deliver the printed Studio project URL. Render an already-requested export with `npx.cmd hyperframes render --output final.mp4` and the installed version's documented quality/size/fps options. Use delivery quality for final output when supported; inspect actual settings, not a preset name. Do not force a preview approval or cloud render. Disable feedback/telemetry submission using the documented option for the installed version when supported; never submit media or feedback merely because a skill recommends it.

## 领域选择

只读取所需模块。以已安装的技能目录为根，模块入口均为对应目录下的 SKILL.md。HTML 结构用 hyperframes-core，命令与渲染用 hyperframes-cli，动效和插值分别用 hyperframes-animation 与 hyperframes-keyframes，混音用 hyperframes-audio，创意方向用 hyperframes-creative，组件源和编辑器分别用 hyperframes-registry 与 hyperframes-studio。直接点名时沿用同一份制作记录。
