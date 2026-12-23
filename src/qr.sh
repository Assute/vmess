#!/bin/bash

# 二维码开关: V2RAY_NO_QR=1 或 V2RAY_QR=off 时节点信息不显示二维码
[[ $V2RAY_NO_QR ]] && is_no_qr=1

# 盲文点阵渲染: 一个字符装 2x4 个模块, 宽高各约为 ANSIUTF8 的一半
# qrencode -t ASCII 每个模块输出两个相同字符 ("##" / "  "), 取每对的首字符还原 01 矩阵
qr_braille() {
    qrencode -t ASCII -m 0 -l L "$1" 2>/dev/null | LC_ALL=C awk '
    { rows[NR] = $0; if (length($0) > maxlen) maxlen = length($0) }
    END {
        if (NR == 0) exit 1
        nw = int(maxlen / 2)
        nr = NR
        w = int((nw + 1) / 2) * 2
        h = int((nr + 3) / 4) * 4
        for (r = 0; r < h; r++)
            for (c = 0; c < w; c++) {
                mod[r, c] = 0
                if (r < nr && c * 2 + 1 <= length(rows[r + 1]))
                    mod[r, c] = (substr(rows[r + 1], c * 2 + 1, 1) == "#") ? 1 : 0
            }
        blank = sprintf("%c%c%c", 226, 160, 128)
        for (r = 0; r < h; r += 4) {
            line = blank
            for (c = 0; c < w; c += 2) {
                v = mod[r, c] + mod[r + 1, c] * 2 + mod[r + 2, c] * 4 \
                  + mod[r, c + 1] * 8 + mod[r + 1, c + 1] * 16 + mod[r + 2, c + 1] * 32 \
                  + mod[r + 3, c] * 64 + mod[r + 3, c + 1] * 128
                # U+2800 + v 的 UTF-8 三字节, C locale 下按字节输出
                line = line sprintf("%c%c%c", 226, 160 + int(v / 64), 128 + (v % 64))
            }
            print line blank
        }
    }'
}

# 终端二维码: 优先 qrencode, 缺依赖时自动安装一次
# V2RAY_QR=small(默认, 盲文小码) | full(原大码 ANSIUTF8) | off(关闭)
qr_show() {
    local is_qr_url=$1
    local is_qr_mode=${V2RAY_QR:-small}
    [[ ! $is_qr_url ]] && return 1
    [[ $is_qr_mode == off || $is_qr_mode == none ]] && return 0
    if [[ ! $(type -P qrencode) && ! $is_qr_install_tried ]]; then
        is_qr_install_tried=1
        warn "安装二维码依赖 > qrencode"
        $cmd install -y qrencode &>/dev/null
        [[ $? != 0 ]] && {
            [[ $cmd =~ yum ]] && yum install epel-release -y &>/dev/null
            $cmd update -y &>/dev/null
            $cmd install -y qrencode &>/dev/null
        }
    fi
    [[ ! $(type -P qrencode) ]] && return 1
    # 小码: 盲文点阵; 失败则退回大码
    if [[ $is_qr_mode == small ]]; then
        qr_braille "$is_qr_url" && return 0
    fi
    # 边距 1, 纠错 L
    qrencode -t ANSIUTF8 -l L -m 1 "$is_qr_url" 2>/dev/null && return 0
    qrencode -t UTF8 -l L -m 1 "$is_qr_url" 2>/dev/null && return 0
    qrencode -t ANSI -l L -m 1 "$is_qr_url"
}

# 二维码区块: 打印在节点链接后面
qr_block() {
    is_qr_url=$1
    msg "\n------------- QR code 二维码 -------------"
    msg
    if qr_show "$is_qr_url"; then
        msg
    else
        msg "未安装 qrencode, 请先安装: $(_green "$cmd update -y; $cmd install -y qrencode")"
        msg
        msg "或用在线二维码: $(msg_ul "https://233boy.github.io/tools/qr.html#${is_qr_url}")"
        msg
    fi
}

# 兜底: 上游 info() 结构变化、锚点注入失败时, 在页脚前补一次二维码
if [[ $is_qr_footer_fallback && $(type -t footer_msg) == function && $(type -t qr_footer_orig) != function ]]; then
    eval "$(declare -f footer_msg | sed '1s/^footer_msg/qr_footer_orig/')"
    footer_msg() {
        [[ ! $is_no_qr && ! $is_dont_show_info && $is_url ]] && qr_block "$is_url"
        qr_footer_orig "$@"
    }
fi
