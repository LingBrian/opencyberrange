# 第二阶段本地化进度

前端采用 Vue I18n 11；语言资源集中在 `platform/frontend/src/locales/`，默认简体中文，可在页面右上角切换英语。选择保存在浏览器本地存储中，刷新后保持。前端请求通过 `Accept-Language` 告知后端语言偏好。

已处理登录、注册、初始化向导、密码修改、侧边导航、学员仪表盘、练习列表、手册列表、首次引导与预构建提示。后端将常见认证、初始化及参数校验错误的 `detail` / `msg` 翻译为中文，保留 HTTP 状态、错误代码及 JSON 字段名。安装脚本的主菜单、部署场景菜单、平台管理菜单和平台安装器菜单已汉化。

检查命令：

```bash
cd platform/frontend
npm ci
npm run check:i18n
npm run audit:i18n
npm run build
```

`audit:i18n` 仅列出 Vue 模板中的英文候选文本，需人工辨别命令、协议字段及品牌名称。当前仍有约 1220 处候选项，集中在 `Admin.vue`、`InstructorPanel.vue`、`Dashboard.vue` 和 `TrackDetail.vue`。其余后端 API 提示及 Shell 进度/错误信息也未全部翻译。第二阶段尚未完成，不能将当前版本称作完整汉化。
