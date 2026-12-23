# v2ray 一键安装脚本 — 二维码增强版

基于 [233boy/v2ray](https://github.com/233boy/v2ray) 修改：节点信息输出后直接跟一块**可扫描的终端二维码**，不用再单独敲 `v2ray qr`，也不用开网页生成。

# 一键安装

root 身份执行（Debian / Ubuntu / CentOS，x86_64 或 arm64）：

```bash
bash <(wget -qO- https://raw.githubusercontent.com/Assute/vmess/main/install.sh)
```

没有 wget 时用 curl：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/Assute/vmess/main/install.sh)
```

安装过程中会在节点信息（协议、地址、端口、UUID、链接）之后，紧接着打印对应节点链接的二维码。装完、以后每次 `v2ray info` / `v2ray add`，也都会带上二维码。

已安装后再次执行同一条安装命令，不再提示“已安装”，而是直接进入 `v2ray` 菜单（带参数时仍提示用 `v2ray reinstall` 重装）。

# 改了哪里

- `src/core.sh`：`info()` 打印完节点链接后调用 `qr_block "$is_url"`；`v2ray qr` 复用同一套输出。
- `src/qr.sh`：新增二维码模块。
  - 用 `qrencode -t ANSIUTF8` 画**实心方块**（黑底白块，手机扫得动），旧版或不兼容时自动退到 `UTF8` / `ANSI`。
  - 边距 2、纠错 L：四周留出白边，避免贴着深色终端背景。
  - 终端里没装 `qrencode` 时自动安装一次（apt / yum）；装不上就打印在线二维码链接兜底，不影响安装流程。
  - 曾试过用盲文点阵把二维码压到一半大小，实际点阵太稀、扫码器识别不了，已废弃。
- `install.sh`：安装阶段先装 `qrencode`（失败不中止）；脚本包直链指向本仓库的 `v2ray-qr-code.zip`；下载后若包内没有二维码模块会自动注入，兼容上游脚本包。

# 使用说明

- 关闭二维码：`V2RAY_NO_QR=1 v2ray info` 或 `V2RAY_QR=off v2ray info`
- 默认就是实心方块：`V2RAY_QR=full`（不设也一样）
- 单独看二维码：`v2ray qr`
- 只看纯链接（不带二维码）：`v2ray url`
- 其他命令与上游一致：`v2ray help`

只更新二维码模块（不动节点配置）：

```bash
wget -qO /etc/v2ray/sh/src/qr.sh https://raw.githubusercontent.com/Assute/vmess/main/src/qr.sh
```

扫码端直接用 v2rayN / Shadowrocket / v2rayNG 等客户端扫描终端里的二维码即可导入节点。

# 注意

- 终端里要画实心、能扫的方块，一个二维码模块至少占一个字符宽，所以二维码宽度由链接长度决定：链接越长，码越大（VMess 的 base64 链接通常 45–57 个模块，约 55–65 列）。
- 觉得太大可以：调小终端字号、把终端窗口拉宽（避免自动换行把码切断），或 `V2RAY_QR=off` 关掉，用 `v2ray url` 复制链接。
- 二维码用 `ANSIUTF8` 自带的黑底白块配色，不受终端深浅色主题影响；窗口宽度小于二维码宽度时会被换行截断，务必拉宽。
- 本脚本只做终端展示，不修改节点协议与配置内容；二维码内容就是 `v2ray url` 输出的那条链接。
- 依赖：`wget unzip jq qrencode`，脚本会自动安装。

# 致谢与许可

- 原作者：[233boy](https://github.com/233boy/v2ray)，脚本逻辑与版权归原作者所有。
- 本项目仅在其基础上增加终端二维码输出。
- 许可证：[GPL-3.0](LICENSE)（与上游一致）。
