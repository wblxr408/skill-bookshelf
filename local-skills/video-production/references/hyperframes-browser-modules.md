# HyperFrames 接入浏览器预览模块

先检查 `.mjs` 的宿主依赖、绘制入口和内部状态。能直接按时间绘制的模块，在 `hf-seek` 里调用其绘制函数。依赖浏览器时钟且逐步累积状态的模块，可以用固定时间步推进，并在回跳时从初始状态重放。下列接法在 Windows 的 HyperFrames 0.9.7 上用 Originkit [Single Glass Keyboard](https://www.originkit.dev/components/single-glass-keyboard) 验证。

1. 将所需 `.mjs` 和依赖作为项目本地资源。保留预览文件，为项目生成一份接入副本。玻璃键帽从 `globalThis.__compifyGlobals` 读取 `react` 和 `react/jsx-runtime`，两者须来自同一套 React。先设置宿主再动态导入组件。该样本用本地 ES 模块打包 React 18.3.1、React DOM 和 GSAP。
2. 只替换组件副本内的 `requestAnimationFrame` 和 `cancelAnimationFrame`，例如在模块开头导入以下别名。这样浏览器及 HyperFrames 的其他动画照常运行。这个 WebGL2 样本在创建上下文时设 `preserveDrawingBuffer: true`，使停在同一时刻时可继续捕获已画好的画面。固定画布尺寸，关闭依赖真实指针的交互，等待所需字体和资源就绪。

   ```js
   import {
     requestTick as requestAnimationFrame,
     cancelTick as cancelAnimationFrame,
   } from "./keycap-clock.mjs";
   ```

   ```js
   // keycap-clock.mjs
   const callbacks = new Map();
   let nextId = 0;

   export function requestTick(callback) {
     const id = ++nextId;
     callbacks.set(id, callback);
     return id;
   }

   export function cancelTick(id) {
     callbacks.delete(id);
   }

   export function clearTicks() {
     callbacks.clear();
   }

   export function runTick(milliseconds) {
     for (const id of [...callbacks.keys()]) {
       const callback = callbacks.get(id);
       callbacks.delete(id);
       callback?.(milliseconds);
     }
   }
   ```

3. 在根合成声明固定尺寸、时长和帧率。监听 `hf-seek` 的 `event.detail.time`，换算成镜头内的秒数。样本在根合成从 0 秒开始，24 fps 对应 48 Hz 模拟步。用 `Math.round(localSeconds * 48)` 得出目标步，传 `step * 1000 / 48` 给 `runTick`。首次从步 0 开始，向前跳时补完中间步。回跳时用 React DOM 的 `flushSync` 卸载组件，清空队列，重新挂载并从步 0 推进。重复请求同一步时保留现有画面。这个时钟实例服务一个组件，多个独立实例应各自管理队列和复位。
4. 在入口同步登记 `window.__hf.buildReady[compositionId]`，让它等到导入、挂载和首帧绘制完成。用 `window.__timelines[compositionId]` 注册有实际动作的暂停 GSAP 时间轴。样本由 GSAP 控制外层淡入和淡出，由 `hf-seek` 驱动键帽绘制。以根合成 ID 为键，在时间轴构建完成后再登记。

在实际 HyperFrames 运行时验证向前跳、向后跳、再次进入同一时刻及暂停。不同时间应有可见差异，同一时刻应可复现。样本在 `0.25 → 1.50 → 0.25 → 1.50 → 1.50` 秒的验证中，两个时间点有画面差异，回跳、重访和停留的截图逐像素一致。HyperFrames 0.9.7 用单 worker 和软件 WebGL 导出了 640×360、24 fps、2 秒的 H.264 MP4，48 帧均可解码且键帽可见。

```powershell
$env:HYPERFRAMES_NO_TELEMETRY='1'
npx.cmd --yes hyperframes@0.9.7 render . --output keycap.mp4 --fps 24 --workers 1 --no-browser-gpu
```

上述结果适用于这个模块、这个渲染配置和短镜头。长镜头回跳的成本随重放步数增长。需要频繁跳转时，优先提取能直接按时间求值的绘制入口，或在动态效果已经定稿时将它作为预渲染素材交给 HyperFrames 管理。其他组件先核对自己的宿主、计时和重置行为，再用实际导出验证。
