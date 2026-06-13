# Template Learning Guide · 从模板中学习风格

> 用户给你一个他们喜欢的 HTML 页面/幻灯片模板，你从中**提取设计语言**，然后生成风格一致的新幻灯片。
> 不只是"模仿颜色"——而是真正理解模板的**视觉系统**，并复现它。

---

## 工作流总览

```
用户提供模板 → ① 读取分析 → ② 提取设计令牌 → ③ 生成主题 CSS → ④ 创作新幻灯片 → ⑤ 验证一致性
```

---

## ① 读取模板

用户可能以以下几种方式提供模板：

| 来源 | Agent 操作 |
|---|---|
| **本地 HTML 文件** | `read` 读取文件内容 |
| **URL / 网页链接** | 用 `curl` 下载 HTML（不要用浏览器打开） |
| **CSS 文件** | 直接读取，提取 CSS 自定义属性 |
| **截图/设计稿** | 💡 这超出了本 skill 范围——需要用户提供实际的 HTML/CSS |
| **描述风格**（"像 Apple 发布会那种"） | 从已有的 36 个主题中推荐最接近的，或在推荐主题上做自定义 |

### HTML 文件阅读重点

读取模板时，重点关注以下结构：

```html
<!-- 设计令牌（CSS 自定义属性，优先级最高） -->
<style>:root { --my-color: #xxx; ... }</style>
<!-- 或外部 CSS 文件中的 :root / html {} 块 -->

<!-- 字体引入 -->
<link href="https://fonts.googleapis.com/...">

<!-- 布局模式 -->
<div class="card">...  <!-- 卡片、容器 -->
<div class="grid g2">... <!-- 网格布局 -->
<section class="section">... <!-- 分区 -->

<!-- 特殊效果 -->
class="gradient" / class="glow" / data-anim="..."
```

---

## ② 提取设计令牌（Token Extraction）

模板中可能包含以下设计令牌来源（按优先级从高到低）：

### 优先级 A：CSS 自定义属性（最理想）

```css
:root {
  --bg: #0f0f23;
  --text: #e0e0ff;
  --accent: #ff6b6b;
  /* ... 直接映射到本 skill 的 token 体系 */
}
```

如果模板使用 CSS 自定义属性，**直接一对一映射**到本 skill 的 token 名：

| 模板中的 token | 映射到本 skill 的 |
|---|---|
| `--bg` / `--background` / `--color-bg` | `--bg` |
| `--text` / `--color-text` / `--fg` | `--text-1` |
| `--text-secondary` / `--muted` | `--text-2` |
| `--primary` / `--brand` / `--color-primary` | `--accent` |
| `--secondary` / `--color-secondary` | `--accent-2` |
| `--surface` / `--card` / `--panel` | `--surface` |
| `--border` / `--stroke` | `--border` |
| `--radius` / `--rounded` / `--corner` | `--radius` |
| `--shadow` / `--elevation` | `--shadow` |
| `--font-sans` / `--font-body` | `--font-sans` |
| `--font-display` / `--font-heading` | `--font-display` |
| `--font-mono` / `--font-code` | `--font-mono` |
| `--success` / `--green` | `--good` |
| `--warning` / `--yellow` / `--orange` | `--warn` |
| `--error` / `--danger` / `--red` | `--bad` |

### 优先级 B：直接从 CSS 规则中提取

如果模板没有使用 CSS 变量，但有具体的 CSS 选择器，从规则中提取值：

```css
/* 从具体规则提取 */
body { background: #1a1a2e; color: #eee; }
.card { background: #16213e; border-radius: 12px; }
h1 { font-family: 'Poppins', sans-serif; font-size: 48px; font-weight: 700; }
a { color: #e94560; }
```

### 优先级 C：从 HTML 属性/内联样式中提取

```html
<body style="background:#0a0a0a;color:#fff;">
<h1 style="font-family:'Space Grotesk';font-size:64px;">Title</h1>
```

### 提取清单（按重要性排序）

```
□ 背景色（--bg）
□ 文字色（--text-1, --text-2, --text-3）
□ 主题色/品牌色（--accent）
□ 辅助色（--accent-2, --accent-3）
□ 卡片背景色（--surface）
□ 边框色（--border）
□ 圆角（--radius, --radius-sm, --radius-lg）
□ 阴影（--shadow, --shadow-lg）
□ 正文字体（--font-sans）
□ 标题字体（--font-display）
□ 等宽字体（--font-mono）
□ 成功/警告/危险色（--good, --warn, --bad）
□ 渐变（--grad, --grad-soft）
□ 字重/字号层级
□ 间距模式（--spacing / padding / gap 的常见值）
```

---

## ③ 生成主题 CSS 文件

使用提取的令牌生成兼容本 skill 体系的 `.css` 文件。

### 使用脚本（推荐）

```bash
# 从 HTML 文件自动提取并生成主题
bash scripts/learn-theme-from.sh path/to/template.html --name my-new-theme
```

脚本会：
1. 读取 HTML 中的 CSS 变量和样式规则
2. 提取颜色、字体、圆角、阴影
3. 生成 `assets/themes/my-new-theme.css`
4. 输出一份提取报告（哪些找到了，哪些用了默认值）

### 手动生成

如果脚本不够用（模板结构特殊），手动创建一个主题文件：

```css
/* theme: my-learned-theme */
:root{
  /* ★ 必填——从模板提取的色值 */
  --bg:#...;
  --bg-soft:#...;
  --surface:#...;
  --surface-2:#...;
  --border:rgba(...);
  --border-strong:rgba(...);
  --text-1:#...;
  --text-2:#...;
  --text-3:#...;
  --accent:#...;
  --accent-2:#...;
  --accent-3:#...;
  --good:#...;
  --warn:#...;
  --bad:#...;

  /* ★ 渐变——如果没有自然渐变，用 accent 的单色渐变 */
  --grad:linear-gradient(135deg,var(--accent),var(--accent-2));
  --grad-soft:linear-gradient(135deg,var(--surface-2),var(--bg-soft));

  /* ★ 圆角——从模板的 border-radius 提取 */
  --radius:...;
  --radius-sm:...;
  --radius-lg:...;

  /* ★ 阴影——从模板的 box-shadow 提取 */
  --shadow:...;
  --shadow-lg:...;

  /* ★ 字体——从 font-family 提取，回退链保留 */
  --font-sans:'...','Noto Sans SC',sans-serif;
  --font-serif:'...',Georgia,serif;
  --font-mono:'...',monospace;
  --font-display:var(--font-sans);

  /* ★ 字距 */
  --letter-tight:...;
  --letter-normal:...;
}
```

**关键规则**：
- 所有 18 个颜色 token **必须填**（找不到的用智能推断：从背景推断 `bg-soft`，从 accent 推断 `accent-2/3`）
- 圆角找不到时默认 `--radius:12px; --radius-sm:8px; --radius-lg:20px;`
- 阴影找不到时默认 `--shadow:0 10px 30px rgba(0,0,0,.08);`
- 字体找不到时保留默认（Inter / Noto Sans SC）

### 颜色推断规则

当模板只提供了部分颜色时（常见情况），用以下规则补全：

| 缺的 token | 推断规则 |
|---|---|
| `--bg-soft` | `--bg` 的 HSL 亮度 +5~8% |
| `--surface` | 浅色主题用 `--bg`；深色主题用 `--bg` 亮度 +3~5% |
| `--surface-2` | `--surface` 的 HSL 亮度再 ±3% |
| `--accent-2` | `--accent` 色相偏移 -20~+20°，饱和度不变 |
| `--accent-3` | `--accent` 色相偏移 +40~+60° |
| `--text-2` | `--text-1` 的 HSL 亮度降低 40% |
| `--text-3` | `--text-1` 的 HSL 亮度降低 60% |
| `--border` | `--text-1` 带 0.08~0.12 alpha |
| `--border-strong` | `--text-1` 带 0.2~0.3 alpha |

---

## ④ 创作风格一致的新幻灯片

### 方法 A：用学到的新主题（推荐）

```html
<link rel="stylesheet" id="theme-link" href="../assets/themes/my-learned-theme.css">
```

然后像使用任何内置主题一样创作幻灯片。新的 deck 会自动继承学习到的颜色、字体和间距。

### 方法 B：直接复用模板的 HTML 结构

如果模板中包含了独特的布局组件（如特殊格式的卡片、时间线、数据面板等），把这些组件的 **HTML 结构 + CSS 类名** 提取出来，在新 deck 中复用它。这样不仅颜色像，**骨架也像**。

### 方法 C：混合——主题 + 结构

- 颜色/字体 → 生成主题 CSS
- 特殊布局 → 提取 HTML 片段存入 `templates/single-page/` 供复用
- 特殊动画 → 提取 CSS animation 规则

### 模板特有组件提取

当模板包含独特的设计元素时，把它们抽成可复用的布局：

```
模板中有个特殊的数据卡片：
┌─────────────────────────────┐
│  ▲ icon                      │
│  $12.4M   Revenue            │
│  ↑ 23.4%  vs last quarter    │
│  [trend sparkline]           │
└─────────────────────────────┘

→ 提取为 templates/single-page/metric-card.html
→ 其他创作者也可以直接用
```

---

## ⑤ 验证一致性

创作完成后，逐项验证：

- [ ] **颜色一致**？--bg, --text-1, --accent 与模板差多少？主要色值 ΔE < 5（肉眼不可见差异）
- [ ] **字体一致**？使用了相同的 font-family 和相近的字重/字号
- [ ] **圆角一致**？卡片、按钮、容器的 border-radius 匹配
- [ ] **阴影一致**？卡片的 elevation 感是否相同
- [ ] **间距一致**？内边距、组件间距、行高的比例感
- [ ] **氛围一致**？深色/浅色、严肃/活泼、科技/温润——整体感觉对得上

---

## 常见的模板学习场景

### 场景：用户给了一个公司的品牌页面

```
用户： "帮我把这个页面做成 PPT 风格"
URL:   https://company.com/about
```

1. 下载 HTML：`curl -sL https://company.com/about > /tmp/brand-template.html`
2. 提取 CSS 变量（如果用了 Tailwind，提取 color config）
3. 提取品牌色、字体、按钮样式
4. 生成 `corporate-[brand].css` 主题
5. 用该主题制作幻灯片

### 场景：用户给了一个 Figma 风格的截图描述

```
用户： "我想做一个像 Linear 那样的暗色风格"
```

1. 从记忆或搜索中了解 Linear 的视觉系统
2. 选择最接近的内置主题：`catppuccin-mocha` + `tokyo-night`
3. 在推荐主题基础上手动调整 token（更低的 --radius，更细的 --border）
4. 标记为 "inspired by Linear"

### 场景：用户给了一个很复杂的既有网页

```
用户： "这是我公司官网的首页，我想要汇报 PPT 用这个风格"
```

1. 只看 CSS 变量和 `:root`——别被具体页面内容干扰
2. 提取品牌色和字体就好
3. 布局不要照搬官网（官网是长滚动，PPT 是分页）

---

## 反例（不要做的事）

- ❌ 把模板里所有的 CSS 全部复制到主题文件中——只提取 token，不保留页面特定的样式
- ❌ 提取了颜色但字体用了默认——字体是风格的关键组成部分
- ❌ 深色模板提取后忘了调 `--grad-soft`——渐变不对会穿帮
- ❌ 用户给了个设计稿截图就硬提取——无法从图片准确提取色值（推荐用取色工具/手动指定）
- ❌ 提取完了不做验证——颜色差 5% 肉眼看不出来，差 15% 就"有点不对劲"
