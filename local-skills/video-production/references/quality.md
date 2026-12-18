# One acceptance pass

Preserve the user's target and any stronger applicable backend requirement. Review quality can save capture time; delivery quality cannot silently reduce resolution, fps, source clarity, audio, motion blur needed for readability or information completeness. Saving interviews and duplicate work is distinct from omitting review.

Inspect actual playback at intended display size and the start, each key state, transitions and ending. Watch once for meaning and rhythm; revisit only defects and affected sections. Listen to the encoded output when it contains audio. A contact sheet supports framing review; it does not establish audio sync or smooth playback.

| Domain | Evidence required for this cut |
|---|---|
| story | Message and product behavior match supplied material; key claim and result understandable at timed beats; no invented feature or false source. |
| legibility | Text/subtitles fit at delivery size, have sufficient contrast and reading time; important labels aren't covered, stretched or blurred. |
| framing | Subject, intended crop and safe area survive camera and transition peaks; no accidental blank, missing asset or offscreen subject. |
| motion | Consistent requested-time state, meaningful carry/cuts, readable rests and no unintended strobe. For requested character pops, observe each entrance, overshoot and hold. For important handoffs, watch the same object or action before, across and after the cut. |
| audio | When present/required: speech intelligible, levels avoid clipping, no cut-off words/tails, cues/subtitles aligned, music not masking speech. |

Review motion against the brief and the visible result. A deliberate hold, repeat, offbeat accent, silent scene or minimalist loop can succeed. Use [shot definitions](shot-language.md) for requested techniques. Only an explicit coverage assignment requires the specified categories. Missing required behavior fails. Unobserved behavior remains pending. Report the relevant time span and observation in motion.evidence. For wordless work assess clarity without text and the intended visual idea under story.

For a pace correction, record the affected time span, whether voice, music or action led, the observed cue and the readable hold. Note individual character or transition defects under the existing motion, audio or legibility evidence. Use the same review domains and their existing data shape.

Use the selected backend's runtime/layout/media validators, eliminating duplicate checks. A validator that sampled no relevant frames/elements has not reviewed them. Do not replace visual review with a file/import/startup probe, a checksum or a count of installed files. Do not run unrelated regression suites without specific authorization.

Record status (pass, fail or pending) and timed evidence for each applicable domain in REVIEW.json after observation. For intentionally absent elements, describe the actual design and its effect on comprehension. A defect cannot be waived by a style label.

`video_job.py inspect` checks real width, height, average fps, duration (one-frame tolerance), required audio and decoding of the entire file. It returns exit 2 for failed/pending acceptance, 1 for invalid input/tool errors, 0 only for technical conformance and supplied review evidence. This is not an automatic judgment of beauty or a proof of future output quality.

## 成片声画核对

优先在允许的本地工具里同步观看、试听最终编码的同一版本。用可用的音视频理解能力检查演示操作、字幕、讲解和画面动作是否在同一时间发生。记录实际时间段、预期内容、所见所听及需要修正的地方。对短动作、剪切点、口型或节拍偏差按帧核对，只复核变更处及相邻镜头。确认声音和字幕没有被重复加入。静音项目按静音设计验收。仅有截图、波形或转写时说明缺口，不据此声称已核实同步。不得为分析擅自上传素材。
