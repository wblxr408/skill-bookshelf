# 视频制作与专业运镜

剪辑、运镜与成片验收沿用同一时间轴。收录 20 种可按时间取样的三维运镜、15 组剪辑手法，以及粒子重组、三联画和时间切片预设。

## 安装

将本目录完整复制到技能根目录下的 `video-production/`，保留子目录结构。仓库下载包可用 `python install.py --dest "~/.agents/skills" --only video-production`。分镜与手法查阅无需渲染依赖。JavaScript 预设使用 ES 模块。视频验收需要 Python 3、FFmpeg 和 FFprobe。具体渲染器按工程选择。

## 示例

> 用 $video-production 为城市片设计一段连续俯冲，先让全城轮廓同框，再贴水追船。用船尾波纹匹配车流，最后让灯光聚成片名。

- [技能入口](SKILL.md)
- [20 种运镜和相机参数](references/camera-moves.md) · [三维相机模块](assets/motion-presets/camera-moves.mjs)
- [15 组剪辑手法](references/spectacle.md) · [组合动效模块](assets/motion-presets/spectacle.mjs)
- [按需选用的制作工具和素材来源](references/resource-catalog.md)

## 分发范围

王博 / wblxr408（整理与集成），第三方来源见各条目。公开版使用通用路径。可选引擎按项目接入，合成相机与粒子轨迹不包含城市地图、原片或配乐。Originkit 只收录公开索引与预览地址。onetake 由 Patrick / feitangyuan 提供，按原 PolyForm Noncommercial 许可使用。保留各来源署名与使用条件。外部引擎、组件和媒体按各自许可使用。
