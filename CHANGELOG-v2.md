# v2.0 更新说明

本次迭代：修复破坏配色的严重 Bug，并新增 4 项高价值功能。全部为纯前端改动，无后端、无新依赖。

## 🔴 Bug 修复

| 问题 | 修复 |
| --- | --- |
| 切换色卡后画布颜色错误（用固定 mard 色板解读新色号） | `EditorCanvas` 色板改为按 `editor.pattern.paletteId` 动态取色 |
| 切换色卡后施工图 / PDF / 分板 / 拼板总览 / CSV 色号全错 | `ToolBar`、`StatsPanel` 导出改用当前图纸色板（响应式 computed） |
| 「调整大小」输入框不随文档切换更新 | 用 watch 跟随当前活动文档尺寸自动回填 |
| 3D 预览在无 WebGL 环境抛错、弹窗空白 | 增加 WebGL 能力探测与友好降级提示 |
| 缺 favicon，控制台 404 | 新增拼豆风格 SVG favicon |
| README 写死作者本机 Windows 路径 | 改为通用 pnpm 命令 |

## ✨ 新功能

### 1. 分享链接
工具栏新增「分享链接」按钮，一键复制形如 `https://…/#p=PB1-…` 的网址。对方打开链接即自动载入图纸（优先于本地会话恢复），载入后自动清除 hash 避免刷新覆盖编辑。与原有分享码互通。

### 2. 参考底图
图片转图纸后，原图自动作为半透明底图叠加在画布上，方便逐格对照微调。工具栏可开关显隐、拖动滑杆调透明度。底图仅存于内存，不写入 JSON，也不出现在任何导出图片中。

### 3. 对称绘制
工具栏「对称」下拉提供：关闭 / 左右镜像 / 上下镜像 / 中心对称。铅笔与橡皮绘制时同步镜像落点，一笔仍是一次撤销。油漆桶、取色、选区不受影响。核心落点计算为纯函数 `symmetryPoints()`，已加单测。

### 4. 采购清单
工具栏「采购清单」按色号汇总用量，在「已有」列填入手头库存颗数，自动计算每种色还需购买多少。库存保存在本机浏览器（localStorage），下次打开自动带出。支持打印、导出 CSV、导出可打印 PNG 清单。

## ✅ 验证

- 新增对称绘制、色板一致性回归单测，`pnpm --filter @perler/web test` 全部通过
- core / web / miniprogram 构建与单测、跨端互通测试、预览冒烟测试全部通过
- Chromium 真实交互实测 7 项：色卡切换后画布/统计/CSV 三者颜色一致、对称绘制落点数正确、参考底图开关与滑杆、分享链接跨页载入、采购清单库存联动、WebGL 降级提示——全部通过，控制台零错误

## 📁 主要改动文件

```
apps/web/src/core/session.ts            新增状态：symmetry / reference / inventory / showShopping；URL 载入
apps/web/src/core/editorState.ts        新增 symmetryPoints() 纯函数
apps/web/src/components/EditorCanvas.vue 色板修复 + 参考底图渲染 + 对称绘制
apps/web/src/components/ToolBar.vue      色板修复 + 尺寸同步 + 新按钮/控件
apps/web/src/components/StatsPanel.vue   CSV 导出色板修复
apps/web/src/components/ShoppingDialog.vue 新增采购清单
apps/web/src/components/ThreePreview.vue WebGL 降级
apps/web/src/components/StartWizard.vue 图片导入保留参考底图
apps/web/src/App.vue                    挂载采购清单 + URL 载入优先级
apps/web/index.html + public/favicon.svg 图标
apps/web/test/editorState.test.mjs      新增回归测试
README.md / docs/USAGE.md               文档更新
```
