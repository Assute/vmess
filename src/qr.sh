#!/bin/bash

# 二维码开关: V2RAY_NO_QR=1 或 V2RAY_QR=off 时节点信息不显示二维码
[[ $V2RAY_NO_QR ]] && is_no_qr=1

# 终端二维码: qrencode 实心方块 (ANSIUTF8), 缺依赖时自动安装一次
# V2RAY_QR=full(默认, 实心方块) | off(关闭)
qr_show() {
    local is_qr_url=$1
    local is_qr_mode=${V2RAY_QR:-full}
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
    # 实心方块, 边距 2, 纠错 L: 黑底白块对比度高, 手机可扫
    qrencode -t ANSIUTF8 -l L -m 2 "$is_qr_url" 2>/dev/null && return 0
    qrencode -t UTF8 -l L -m 2 "$is_qr_url" 2>/dev/null && return 0
    qrencode -t ANSI -l L -m 2 "$is_qr_url"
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
