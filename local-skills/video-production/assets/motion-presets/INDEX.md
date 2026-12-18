# 用户预置动效代码

此目录收录本地预设与外部组件的公开预览索引。按[语义目录](../../references/semantic-selection.md)的主要作用归组，每个条目保留一处源码入口。按条目放置源码和它实际依赖的素材。用户为当前任务给出其他目录或具体文件时，直接读取该位置。没有索引时，从文件名和源码说明找候选，再按实际画面判断作用。

## 连续运镜与炫技剪辑

[三维相机模块](camera-moves.mjs)提供 20 条按秒定位的轨迹。可设原点、朝向、尺度和时长，返回机位、目标、上方向、垂直视场角与滚转角。选型、组合及场景接入见[20 种专业运镜](../../references/camera-moves.md)。

本地制作的[组合动效模块](spectacle.mjs)按秒求值，可跳帧，无外部依赖。素材与绘制由项目提供。参数、素材条件和试镜方法见[组合剪法与预设接法](../../references/spectacle.md)。

| 主要作用 | 函数 | 可见效果 |
| --- | --- | --- |
| 组织元素 | `createScatterGather` | 三维点群旋散后重组为建筑、片名或标志。 |
| 递接内容 | `triptychAt` | 左右画幅错开进入和退出，中间镜头持续播放。 |
| 表现状态变化 | `timeSlicesAt` | 相邻画条显示不同时间，先错开再恢复同步。 |

## 通用逐字动效

[逐字弹出](glyph-pop.mjs)按字素生成独立的上冲、过冲和静止保持状态，可设均匀间隔或每字的显式时间点。时间单位为秒，由选定引擎驱动。接法、卡点和验收见[转场与逐字弹出](../../references/motion-craft.md)。第三方素材和动效入口见[资源目录](../../references/resource-catalog.md)。

## 条目索引

| 主要作用 | 条目与预览入口 | 可见效果与适用场景 | 兼容引擎与时间输入 | 可调参数、依赖和使用条件 |
| --- | --- | --- | --- | --- |
| 建立空间 | [Wire Terrain](https://www.originkit.dev/components/wire-terrain) | 相机掠过线框山谷，远处有太阳和雾。适合做有纵深的背景或飞行过渡。 | React / WebGL，原版用浏览器逐帧累积时间。接入时按镜头时间计算飞行距离与相机姿态。 | `speed`、`relief`、`density`、`cameraHeight`、`sunSize`、线色及背景色。可将鼠标转向改为编排的运镜。 |
| 建立空间 | [Block Drift](https://www.originkit.dev/components/block-drift) | 多层立方体成组掠过视点，远端渐显。适合做抽象空间穿行或转场。 | React / Three.js，原版用 `performance.now()` 累积运动。接入时用镜头时间计算着色器的 `uTime`，并由项目驱动绘制。 | 依赖 `three`。可调 `direction`、`speed`、`density`、`cluster`、`blockSize`、`clearCentre` 和配色。 |
| 强调反馈 | [Single Glass Keyboard](https://www.originkit.dev/components/single-glass-keyboard) | 透明玻璃键帽悬浮、转动、折射彩光并下压。适合按键操作特写或产品开场。 | React / WebGL2，原版由浏览器逐帧驱动。接入时将漂浮、光扫、按压和可选指针动作改为由镜头时间驱动。 | `legend`、`mark`、`size`、`dispersion`、`placement`、`speed`。定帧渲染时固定绘制分辨率。 |
| 组织元素 | [Coverflow Gallery](https://www.originkit.dev/components/coverflowgallery) | 中间卡片正对观众，两侧透视倾斜，切换时平滑移位。适合展示产品图、作品或功能卡。 | React / CSS 3D，原版依赖交互、计时器和 CSS 过渡。接入时按镜头时间计算卡片索引、变换和过渡进度。 | `slides`、卡片尺寸、倾角、间距、过渡、标题。示例图来自远程地址，制作时可通过 `slides` 换成本地项目素材。 |

以上四个 Originkit 条目链接至官方预览页。使用时按授权获取所需组件并保留相应署名。它们是浏览器 React 组件。需要逐帧渲染时，参照表中的时间改造接入项目副本，再验证实际画面。

源码入口用相对此索引的链接。兼容性可标为 HyperFrames、onetake、Remotion、纯时间函数或待确认。注明时间输入是秒、帧还是归一化进度。有固定时长、尺寸、帧率、字体或素材要求时一并标注。核对实际源码后再采用，按需读取条目详情。

## Originkit 目录与按需取用

[组件目录 CSV](originkit-catalog.csv) 记录名称、官网分类标识和预览页 URL。2026-11-08 的快照包含 805 个预览页、11 个类别。更新时，用 `npx.cmd originkit list --kind component --json` 获取官方注册表元数据，并用站点地图的 `/components/` 路径匹配注册表 `name`。变体仅在匹配时把路径中的斜杠改为连字符，例如用 `wire-terrain-02` 匹配 `/components/wire-terrain/02`。目录里保留站点地图公布的实际 URL。 [官方站点地图](https://www.originkit.dev/sitemap.xml) · [注册表 CLI](https://www.npmjs.com/package/originkit)

1. 按当前节拍所需的作用查上表和项目已有动效。还需要候选时，从技能根目录运行 `rg -i -m 12 'glass|wire[- ]terrain' assets/motion-presets/originkit-catalog.csv`，或按官网 `category` 缩小范围。未预览条目的语义归组待确认。
2. 打开候选的官网预览，依据镜头用途选定组件。使用项目已获授权的版本或官方提供的导出方式。
3. 在 BRIEF 记录预览地址、版本、来源、使用条件与验证范围。选择 HyperFrames 时见[浏览器预览模块接入指南](../../references/hyperframes-browser-modules.md)。

## 接入与混用

1. 先匹配 BRIEF 中的节拍与用户已选运镜，再确定每个条目用于什么。兼容当前引擎的代码直接接入，纯函数接收当前镜头的局部时间。另一引擎专用的代码可提取独立逻辑或把动作重写为当前引擎的实现。只有页面演示能运行的条目，先把依赖播放顺序的状态改成可按任意时间求值，再纳入镜头。
2. 同一镜头内混用时，为运镜、对象动作、遮罩等明确各自控制的层和属性。例如预置代码驱动外层相机容器，原有组件驱动内层对象动画，两者使用同一镜头时间。避免两个实现同时写同一元素的同一属性。统一裁切范围、节奏和素材样式，检查前后镜头的起点与落点。
3. 将采用的条目、来源、参数和项目中的接入位置记在现有 BRIEF 节拍表或实现说明中，保留源码许可及署名。混用镜头在同一次验收中检查实际播放，并跳转到入场、叠加和出场位置，核对同一时刻的状态是否一致。七类镜头语言仍按画面中实际出现的效果计入覆盖。
