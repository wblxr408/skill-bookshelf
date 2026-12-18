# OpenMotion 云端视频制作

OpenMotion Cloud Studio 用于浏览和改编模板、分析参考片、编辑 OpenMotion 工程，以及在交付需要时做云端预览或渲染。先复用 `openmotion` MCP 连接 `https://motion.open-design.ai/mcp`。用 `openmotion_get_project` 读取目标工作区或明确的工程 ID。连接缺失时按[官方接入说明](https://motion.open-design.ai/mcp-setup)走 Codex 的 OAuth 授权。已有工程沿用其工作区、主时间轴和版本。

## 选择入口

| 当前任务 | 第一步 |
| --- | --- |
| 浏览或改编模板 | 浏览时用 `openmotion_list_templates`。用户选定后，用 `openmotion_get_template` 读取确切的 `templateId`。有可编辑工程时读 `openmotion://workflow/template/start`，只有参考素材时读 `openmotion://workflow/recreate/start`。 |
| 根据参考片制作当前影片 | 读 `openmotion://workflow/recreate/start`，把有出处的切点、运动、文字和声音写进同一 BRIEF。 |
| 把参考片整理为可复用模板 | 读 `openmotion://workflow/video-to-template/start`。 |
| 在 OpenMotion 制作原创影片 | 读 `openmotion://workflow/director/start`，沿用现有 BRIEF 和交付规格。 |
| 修改已有云项目、预览或导出 | 先用确切的 `projectId` 读取工程和当前版本，再读 `openmotion://workflow/production/start`。 |

通过 MCP 的 `resources/read` 读取所选流程。将 OpenMotion 返回的 Motion.md、镜头、转场和配乐位置映射到 BRIEF 的节拍与帧表。选用云端镜头时，在 BRIEF 记录来源、使用许可、项目或模板 ID、工程版本、源入出帧和编入位置。同一份帧表和一次最终混音沿用[现有交接约定](integrated-render.md)。

## 云端工程与本地时间轴交接

- 参考分析、模板试选或单镜头制作沿用已有工程的主时间轴。把确认的节奏、可编辑源码或渲染片段带回现有工程。渲染片段复核画幅、帧率、入出帧与色彩，并由主时间轴统一混音。
- 用户选择在 OpenMotion 继续编辑已有 HyperFrames 工程时，走 Studio 的 [HyperFrames ZIP 导入](https://github.com/nexu-io/openmotion/blob/main/docs/project-archives.md#import-from-hyperframes)。导入包包含 `index.html`、适用配置和保持相对路径的资产。导入会生成独立云端副本。交接前查看副本实际画面、字体、媒体、时间和声音，明确由哪个工程保存后续剪辑。可编辑交付使用工程 ZIP，成片交付使用 MP4。
- 本地素材需要进入云端工程时，使用 `openmotion_import_assets` 的 `prepare_upload` → 预签名 PUT → `upload_ticket`，或使用公开 HTTPS `url`、已有工作区的 `library_asset`。云端工具无法读取本机 `sourcePath`。上传素材、创建云端项目、运行云端渲染或付费生成沿用该任务的授权。

## 预览与交付

用当前工程版本打开 Studio 预览，查看完整画面和声音，并复核跳转、字幕停留和镜头接点。将观察记入同一份验收记录。用户请求云端成片时，用 `openmotion_export_request` 冻结已确认的工程版本，再用 `openmotion_get_project` 查询同一个导出任务至终态。传输异常时用原请求 ID 找回任务。拿到成片后按[统一验收](quality.md)复核，最终素材由本地工程编排时则走原后端的导出入口。`VIDEO.json` 的后端字段沿用本地调度器支持的三种引擎。云端项目的 ID、版本和导出规格记在 BRIEF，由本适配器完成云端操作。
