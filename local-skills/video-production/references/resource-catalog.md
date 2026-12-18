# 视频素材、动效与工具目录

来源与用途核对于 2026-11-14。按节拍所需能力先选少量候选，只取选中的源码或素材。工具文档的能力与当前工程的渲染验证分别记录。第三方技能提供方法和单镜头资源，制作路由沿用本技能。选用时在 BRIEF 记下素材 ID、职责、来源和授权、文件或源码、版本、目标引擎的接法与验证状态。目录条目是按需入口。

| 需要的能力 | 来源与类型 | 取用方式和边界 |
| --- | --- | --- |
| 写有证据的口播、分镜、拆参考片 | [video-production-skills](https://github.com/Ucmp0001/video-production-skills/tree/main/skills) | 取 evidence-story-script、video-shot-planner、video-reference-study 的方法，写回同一 BRIEF |
| 本地切点、抽帧、参考片分析 | [PySceneDetect](https://www.scenedetect.com/docs/head/)／[video-tools-mcp](https://github.com/video-context/video-tools-mcp) | CLI 场景表，或经本地 FFmpeg 的 MCP 检测和抽帧。连续动作和慢接续用实际播放复核 |
| 音乐节奏 | [librosa beat_track](https://librosa.org/doc/main/api/generated/librosa.beat.beat_track.html)／[animation-techniques-kit](https://github.com/platan821/animation-techniques-kit) | 从实际音轨拿候选拍点，手标段落与强调。后者可参考 Remotion 按帧的拍点与动效配方 |
| 中文定稿口播对齐 | [Qwen3-ForcedAligner](https://github.com/QwenLM/Qwen3-ASR)／[video-talkcraft](https://github.com/Vincentwei1021/video-talkcraft/blob/main/README_EN.md) | 以音频和定稿文本得到时间，再选择花字节拍。后者可借 SHOTBOOK 和本地对齐流程 |
| 匹配剪辑、遮挡、音效、带声粗剪 | [motion-pack](https://github.com/ANVEAI/motion-pack) | 优先查 cuts、transitions、type、storyboard、sfx 和 music。项目标注代码 MIT、合成声音和音乐 CC0，按入选文件核对。复杂 WebGL 转场按原实现或近似效果分别审看 |
| 网页动效与声音接续 | [Motion Bang Bang](https://github.com/lowfatgeek/motion-graphics-skill)／[GSAP Flip](https://gsap.com/docs/v3/Plugins/Flip/)／[SplitText](https://gsap.com/docs/v3/Plugins/SplitText/) | 借 HTML/GSAP 示例、同物布局变化和逐字拆分，用当前引擎控制时间。Motion Bang Bang 可借动作对应音效的思路 |
| 逐字花字、文字模板、背景和 UI 动效 | [Opus Motion Library MCP](https://github.com/GovinduSasanka/opus-motion-library#readme)／[Hanazi caption](https://govindusasanka.github.io/opus-motion-library/motion/hanazi-caption/) | 用于找已有动效。可先用公开预览或已配置的 `search_motions`、`preview`、`get_motion`。Hanazi 可参考逐字回弹和多层描边，原样例带背景。取组件或独立逻辑后接管帧时间 |
| 产品镜头卡和可手调粗剪 | [video-shotcraft](https://github.com/Vincentwei1021/video-shotcraft)／[Kdenlive 的 OTIO 支持](https://github.com/KDE/kdenlive-opentimelineio) | 产品片可借镜头卡、预览和剪映导出。需要手调剪辑时可用 OTIO 交换镜头位置和长度，复杂动效仍在源工程维护 |
| 手绘交互流程 | [Tinycharts](https://april-zhu.com/tinycharts)／[Colorfigures](https://april-zhu.com/colorfigures) | Tinycharts 公开展示 28 类，免费技能生成 9 类。取步骤、分支、时间线或爆炸图，选需要的状态组成镜头。Colorfigures 补手绘等距物件 |
| 蓝图、线稿、剖面 | [Anatomy](https://github.com/wheresryan22/anatomy)／[Line Art Animation](https://github.com/JDhruv14/line-art-animation) | 用技术图展示内部和状态变化，或用 SVG 画线、逐层显露。标注和几何关系对照真实资料 |
| 机械拆解、单机运转、整条产线 | [teardown](https://github.com/elvarofficial/teardown)／[machine-skill](https://github.com/AirsupHQ/machine-skill)／[factory-skill](https://github.com/AirsupHQ/factory-skill) | 分别用于可拆装的 3D 机械、单台设备的操作与运转、带工序和物流的微缩工厂。输出可交互页面时挑定状态序列、镜位和可读停留。高拟真外观和模型准确性分别核对 |
| 已有 CAD、参数化机构或需要补建模 | [FreeCAD ExplodedAssembly](https://github.com/JMG1/ExplodedAssembly)／[CAD Power Animations](https://github.com/GordenSun/cad-power-animations)／[Blender MCP](https://github.com/ahujasid/mcp-for-blender) | 有装配数据时优先真实模型和零件层级；可按 CAD 源码做机构或运动镜头；Blender MCP 适合需要编辑 3D 场景、材质、灯光、绑定和镜头的项目 |
| 算法、公式、物理与化学实验 | [Manim](https://github.com/ManimCommunity/manim)／[Motion Canvas](https://github.com/motion-canvas/motion-canvas)／[PhET](https://phet.colorado.edu/en/licensing/) | 公式和推导走 Manim，代码和图形讲解走 Motion Canvas，实验可参考 PhET 的交互、变量和观测设计。PhET 常规 HTML 模拟授权见官方页，直接用画面前核对对应条目和用途 |
| 实拍、环境光、材质和环境模型 | [Pexels 视频 API](https://www.pexels.com/api/)／[Poly Haven](https://polyhaven.com/license) | Pexels 补实拍和环境镜头，Poly Haven 提供 CC0 模型、HDRI 和材质。项目内保留选中条目的出处 |
| 用户提到的 Anima、c code、not me | [同名 Anima 仓库](https://github.com/Garinmckayl/anima)；后两项的原作者入口待核 | 当前找到的 Anima 面向可交互生物机制图。原始出处未确认的条目保留为线索。通用实验先查 PhET 或使用项目已验证的实验模型；流程图用 Tinycharts 或 Motion Canvas，机械线稿用 Anatomy |

**交互页面转成镜头。** 先确认讲哪一段动作。取可复用状态、几何和素材，把播放改成由项目时间控制。若交互仿真依赖历史，按时间步烘焙状态，或将选定镜头预渲染成媒体素材，交给项目的主时间轴。进项目后检查尺寸、帧率、可读停留、实际跳转和最终编码。预渲染应保留来源和足以重做该镜头的动作、相机、素材信息。

## 按需使用 MCP

| 工作 | 已连接时怎么用 | 直接使用的替代入口 |
| --- | --- | --- |
| 按效果找现成部件 | 在 Opus Motion 调 `search_motions`，选条目后用 `get_motion` 查看参数和依赖。用公开动图或渲染片段判断时序。MCP 的 `preview` 可提供静帧 | 浏览 [Opus Motion Gallery](https://govindusasanka.github.io/opus-motion-library/gallery/) 和具体动效页，从源码链接取用所选部件 |
| 量参考片 | 对本地副本用 video-tools 的 `detect_shots` 与 `extract_frames`，复核相邻帧和音轨 | 用 PySceneDetect 导出切点表，或用 FFmpeg 抽指定秒点。连续运镜和柔和转场由看片补记 |
| 调整机械素材和镜头 | Blender MCP 连接实际 Blender 场景，先查已有对象和零件层级，再编辑选中的对象、灯光与相机 | 用已有 CAD 文件、Blender 项目或其 Python 接口，导出受控镜头或模型 |

首次配置见 [Opus Motion 的 MCP 入口](https://github.com/GovinduSasanka/opus-motion-library#for-ai-agents-and-mcp)、[video-tools 安装与工具](https://github.com/video-context/video-tools-mcp#install) 与 [Blender MCP](https://github.com/ahujasid/mcp-for-blender)。Opus Motion 通过本地仓库的 `mcp/server.mjs` 启动，渲染需要 FFmpeg。video-tools 依赖 Node 20+、FFmpeg 和 FFprobe。Blender MCP 需要对应插件和运行中的 Blender。按选中的入口记录工具版本和实际返回。没有服务器时用上表的本地或公开入口完成当前工作。例如可用 FFmpeg 从本地参考片抽指定时间的前后帧：

```powershell
ffmpeg -ss 3.45 -i reference.mp4 -frames:v 1 before.png
ffmpeg -ss 3.60 -i reference.mp4 -frames:v 1 after.png
```

把 3.45 和 3.60 换成实际观察的切点两侧。帧可检查主体位置、构图和可读性。另取带声短段确认节奏。
