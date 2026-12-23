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

# 改了哪里

- `src/core.sh`：`info()` 打印完节点链接后调用 `qr_block "$is_url"`；`v2ray qr` 复用同一套输出。
- `src/qr.sh`：新增二维码模块。
  - 默认 `small`：用盲文点阵（Braille）渲染，一个字符装 2×4 个模块，宽高各约为大码的一半，整块二维码约 25–35 列宽。
  - `full`：原来的 `qrencode -t ANSIUTF8` 大码（旧版或不兼容时自动退到 `UTF8` / `ANSI`）。
  - 终端里没装 `qrencode` 时自动安装一次（apt / yum）；装不上就打印在线二维码链接兜底，不影响安装流程。
- `install.sh`：安装阶段先装 `qrencode`（失败不中止）；脚本包直链指向本仓库的 `v2ray-qr-code.zip`；下载后若包内没有二维码模块会自动注入，兼容上游脚本包。

# 使用说明

- 关闭二维码：`V2RAY_NO_QR=1 v2ray info` 或 `V2RAY_QR=off v2ray info`
- 换回原来大码：`V2RAY_QR=full v2ray info`
- 默认小码：`V2RAY_QR=small`（不设也是它）
- 单独看二维码：`v2ray qr`
- 只看纯链接（不带二维码）：`v2ray url`
- 其他命令与上游一致：`v2ray help`

扫码端直接用 v2rayN / Shadowrocket / v2rayNG 等客户端扫描终端里的二维码即可导入节点。

# 注意

- 小码靠盲文字符（U+2800 区）画点阵，终端字体需支持盲文点阵；部分 SSH 客户端字体缺字会显示成方框，这种情况用 `V2RAY_QR=full` 换回方块大码，或换终端字体（Windows Terminal、FinalShell、Xshell 默认字体一般没问题）。
- 小码点阵的单个点是圆点而非实心方块，如果手机扫不出来：把终端字号调大一档 / 拉宽窗口再扫，或直接 `V2RAY_QR=full` 用大码扫。
- 大码在 SSH 终端里渲染，字体需支持 UTF-8 方块字符；窗口宽度建议 ≥ 80 列。
- 本脚本只做终端展示，不修改节点协议与配置内容；二维码内容就是 `v2ray url` 输出的那条链接。
- 依赖：`wget unzip jq qrencode`，脚本会自动安装。

# 致谢与许可

- 原作者：[233boy](https://github.com/233boy/v2ray)，脚本逻辑与版权归原作者所有。
- 本项目仅在其基础上增加终端二维码输出。
- 许可证：[GPL-3.0](LICENSE)（与上游一致）。
