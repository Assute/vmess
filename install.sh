#!/bin/bash

author=233boy
# github=https://github.com/233boy/v2ray
# 修改版: 节点信息输出后附加可扫描的终端二维码 (src/qr.sh), 安装时自动注入

# bash fonts colors
red='\e[31m'
yellow='\e[33m'
gray='\e[90m'
green='\e[92m'
blue='\e[94m'
magenta='\e[95m'
cyan='\e[96m'
none='\e[0m'
_red() { echo -e ${red}$@${none}; }
_blue() { echo -e ${blue}$@${none}; }
_cyan() { echo -e ${cyan}$@${none}; }
_green() { echo -e ${green}$@${none}; }
_yellow() { echo -e ${yellow}$@${none}; }
_magenta() { echo -e ${magenta}$@${none}; }
_red_bg() { echo -e "\e[41m$@${none}"; }

is_err=$(_red_bg 错误!)
is_warn=$(_red_bg 警告!)

err() {
    echo -e "\n$is_err $@\n" && exit 1
}

warn() {
    echo -e "\n$is_warn $@\n"
}

# root
[[ $EUID != 0 ]] && err "当前非 ${yellow}ROOT用户.${none}"

# yum or apt-get, ubuntu/debian/centos
cmd=$(type -P apt-get || type -P yum)
[[ ! $cmd ]] && err "此脚本仅支持 ${yellow}(Ubuntu or Debian or CentOS)${none}."

# systemd
[[ ! $(type -P systemctl) ]] && {
    err "此系统缺少 ${yellow}(systemctl)${none}, 请尝试执行:${yellow} ${cmd} update -y;${cmd} install systemd -y ${none}来修复此错误."
}

# wget installed or none
is_wget=$(type -P wget)

# x64
case $(uname -m) in
amd64 | x86_64)
    is_jq_arch=amd64
    is_core_arch="64"
    ;;
*aarch64* | *armv8*)
    is_jq_arch=arm64
    is_core_arch="arm64-v8a"
    ;;
*)
    err "此脚本仅支持 64 位系统..."
    ;;
esac

is_core=v2ray
is_core_name=V2Ray
is_core_dir=/etc/$is_core
is_core_bin=$is_core_dir/bin/$is_core
is_core_repo=v2fly/$is_core-core
is_conf_dir=$is_core_dir/conf
is_log_dir=/var/log/$is_core
is_sh_bin=/usr/local/bin/$is_core
is_sh_dir=$is_core_dir/sh
is_sh_repo=$author/$is_core
# 脚本包直链: 取本仓库的二维码增强包 (v2ray-qr-code.zip); 置空则回退到上游 release 的 code.zip
is_sh_zip_url=https://raw.githubusercontent.com/Assute/vmess/main/v2ray-qr-code.zip
is_pkg="wget unzip"
is_config_json=$is_core_dir/config.json
tmp_var_lists=(
    tmpcore
    tmpsh
    tmpjq
    is_core_ok
    is_sh_ok
    is_jq_ok
    is_pkg_ok
)

# tmp dir
tmpdir=$(mktemp -u)
[[ ! $tmpdir ]] && {
    tmpdir=/tmp/tmp-$RANDOM
}

# set up var
for i in ${tmp_var_lists[*]}; do
    export $i=$tmpdir/$i
done

# load bash script.
load() {
    . $is_sh_dir/src/$1
}

# wget add --no-check-certificate
_wget() {
    [[ $proxy ]] && export https_proxy=$proxy
    wget --no-check-certificate $*
}

# print a mesage
msg() {
    case $1 in
    warn)
        local color=$yellow
        ;;
    err)
        local color=$red
        ;;
    ok)
        local color=$green
        ;;
    esac

    echo -e "${color}$(date +'%T')${none}) ${2}"
}

# show help msg
show_help() {
    echo -e "Usage: $0 [-f xxx | -l | -p xxx | -v xxx | -h]"
    echo -e "  -f, --core-file <path>          自定义 $is_core_name 文件路径, e.g., -f /root/${is_core}-linux-64.zip"
    echo -e "  -l, --local-install             本地获取安装脚本, 使用当前目录"
    echo -e "  -p, --proxy <addr>              使用代理下载, e.g., -p http://127.0.0.1:2333"
    echo -e "  -v, --core-version <ver>        自定义 $is_core_name 版本, e.g., -v v5.4.1"
    echo -e "  -h, --help                      显示此帮助界面\n"

    exit 0
}

# install dependent pkg
install_pkg() {
    cmd_not_found=
    for i in $*; do
        [[ ! $(type -P $i) ]] && cmd_not_found="$cmd_not_found,$i"
    done
    if [[ $cmd_not_found ]]; then
        pkg=$(echo $cmd_not_found | sed 's/,/ /g')
        msg warn "安装依赖包 >${pkg}"
        $cmd install -y $pkg &>/dev/null
        if [[ $? != 0 ]]; then
            [[ $cmd =~ yum ]] && yum install epel-release -y &>/dev/null
            $cmd update -y &>/dev/null
            $cmd install -y $pkg &>/dev/null
            [[ $? == 0 ]] && >$is_pkg_ok
        else
            >$is_pkg_ok
        fi
    else
        >$is_pkg_ok
    fi
}

# download file
download() {
    case $1 in
    core)
        link=https://github.com/${is_core_repo}/releases/latest/download/${is_core}-linux-${is_core_arch}.zip
        [[ $is_core_ver ]] && link="https://github.com/${is_core_repo}/releases/download/${is_core_ver}/${is_core}-linux-${is_core_arch}.zip"
        name=$is_core_name
        tmpfile=$tmpcore
        is_ok=$is_core_ok
        ;;
    sh)
        link=${is_sh_zip_url:-https://github.com/${is_sh_repo}/releases/latest/download/code.zip}
        name="$is_core_name 脚本"
        tmpfile=$tmpsh
        is_ok=$is_sh_ok
        ;;
    jq)
        link=https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-linux-$is_jq_arch
        name="jq"
        tmpfile=$tmpjq
        is_ok=$is_jq_ok
        ;;
    esac

    msg warn "下载 ${name} > ${link}"
    if _wget -t 3 -q -c $link -O $tmpfile; then
        mv -f $tmpfile $is_ok
    fi
}

# get server ip
get_ip() {
    export "$(_wget -4 -qO- https://one.one.one.one/cdn-cgi/trace | grep ip=)" &>/dev/null
    [[ -z $ip ]] && export "$(_wget -6 -qO- https://one.one.one.one/cdn-cgi/trace | grep ip=)" &>/dev/null
}

# check background tasks status
check_status() {
    # dependent pkg install fail
    [[ ! -f $is_pkg_ok ]] && {
        msg err "安装依赖包失败"
        msg err "请尝试手动安装依赖包: $cmd update -y; $cmd install -y $is_pkg"
        is_fail=1
    }

    # download file status
    if [[ $is_wget ]]; then
        [[ ! -f $is_core_ok ]] && {
            msg err "下载 ${is_core_name} 失败"
            is_fail=1
        }
        [[ ! -f $is_sh_ok ]] && {
            msg err "下载 ${is_core_name} 脚本失败"
            is_fail=1
        }
        [[ ! -f $is_jq_ok ]] && {
            msg err "下载 jq 失败"
            is_fail=1
        }
    else
        [[ ! $is_fail ]] && {
            is_wget=1
            [[ ! $is_core_file ]] && download core &
            [[ ! $local_install ]] && download sh &
            [[ $jq_not_found ]] && download jq &
            get_ip
            wait
            check_status
        }
    fi

    # found fail status, remove tmp dir and exit.
    [[ $is_fail ]] && {
        exit_and_del_tmpdir
    }
}

# parameters check
pass_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
        online)
            err "如果想要安装旧版本, 请转到: https://github.com/233boy/v2ray/tree/old"
            ;;
        -f | --core-file)
            [[ -z $2 ]] && {
                err "($1) 缺少必需参数, 正确使用示例: [$1 /root/$is_core-linux-64.zip]"
            } || [[ ! -f $2 ]] && {
                err "($2) 不是一个常规的文件."
            }
            is_core_file=$2
            shift 2
            ;;
        -l | --local-install)
            [[ ! -f ${PWD}/src/core.sh || ! -f ${PWD}/$is_core.sh ]] && {
                err "当前目录 (${PWD}) 非完整的脚本目录."
            }
            local_install=1
            shift 1
            ;;
        -p | --proxy)
            [[ -z $2 ]] && {
                err "($1) 缺少必需参数, 正确使用示例: [$1 http://127.0.0.1:2333 or -p socks5://127.0.0.1:2333]"
            }
            proxy=$2
            shift 2
            ;;
        -v | --core-version)
            [[ -z $2 ]] && {
                err "($1) 缺少必需参数, 正确使用示例: [$1 v1.8.1]"
            }
            is_core_ver=v${2#v}
            shift 2
            ;;
        -h | --help)
            show_help
            ;;
        *)
            echo -e "\n${is_err} ($@) 为未知参数...\n"
            show_help
            ;;
        esac
    done
    [[ $is_core_ver && $is_core_file ]] && {
        err "无法同时自定义 ${is_core_name} 版本和 ${is_core_name} 文件."
    }
}

# exit and remove tmpdir
exit_and_del_tmpdir() {
    rm -rf $tmpdir
    [[ ! $1 ]] && {
        msg err "哦豁.."
        msg err "安装过程出现错误..."
        echo -e "反馈问题) https://github.com/${is_sh_repo}/issues"
        echo
        exit 1
    }
    exit
}

# 给脚本包注入二维码输出: 包内已带则跳过; 上游包则在 info() 的 URL 行后插入调用
qr_patch_core() {
    local sh_dir=$1
    local core_sh=$sh_dir/src/core.sh
    local qr_sh=$sh_dir/src/qr.sh
    [[ -f $core_sh ]] || return 1
    grep -q 'qr_block' $core_sh && return 0

    cat >$qr_sh <<'QR_EOF'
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
QR_EOF

    # 在 info() 的 URL 输出行后插入二维码调用
    awk '
    {
        if (index($0, "info_list[12]") && index($0, "-------------")) anchor = 1
        if (anchor && index($0, "msg \"\\e[4;${is_color}m${is_url}\\e[0m\"")) {
            print
            print "        [[ ! $is_no_qr ]] && qr_block \"$is_url\""
            anchor = 0
            hit = 1
            next
        }
        print
    }
    END { exit(hit ? 0 : 3) }
    ' $core_sh >$core_sh.qr
    if [[ $? == 0 ]]; then
        mv -f $core_sh.qr $core_sh
        echo "" >>$core_sh
        echo '[[ -f $is_sh_dir/src/qr.sh ]] && load qr.sh' >>$core_sh
    else
        rm -f $core_sh.qr
        msg warn "上游 info() 结构已变化, 二维码改为显示在信息末尾"
        echo "" >>$core_sh
        echo 'is_qr_footer_fallback=1' >>$core_sh
        echo '[[ -f $is_sh_dir/src/qr.sh ]] && load qr.sh' >>$core_sh
    fi
}

# main
main() {

    # check old version
    [[ -f $is_sh_bin && -d $is_core_dir/bin && -d $is_sh_dir && -d $is_conf_dir ]] && {
        err "检测到脚本已安装, 如需重装请使用${green} ${is_core} reinstall ${none}命令."
    }

    # check parameters
    [[ $# -gt 0 ]] && pass_args $@

    # show welcome msg
    clear
    echo
    echo "........... $is_core_name script by $author .........."
    echo

    # start installing...
    msg warn "开始安装..."
    [[ $is_core_ver ]] && msg warn "${is_core_name} 版本: ${yellow}$is_core_ver${none}"
    [[ $proxy ]] && msg warn "使用代理: ${yellow}$proxy${none}"
    # create tmpdir
    mkdir -p $tmpdir
    # if is_core_file, copy file
    [[ $is_core_file ]] && {
        cp -f $is_core_file $is_core_ok
        msg warn "${yellow}${is_core_name} 文件使用 > $is_core_file${none}"
    }
    # local dir install sh script
    [[ $local_install ]] && {
        >$is_sh_ok
        msg warn "${yellow}本地获取安装脚本 > $PWD ${none}"
    }

    timedatectl set-ntp true &>/dev/null
    [[ $? != 0 ]] && {
        msg warn "${yellow}\e[4m提醒!!! 无法设置自动同步时间, 可能会影响使用 VMess 协议.${none}"
    }

    # install dependent pkg
    install_pkg $is_pkg &

    # jq
    if [[ $(type -P jq) ]]; then
        >$is_jq_ok
    else
        jq_not_found=1
    fi
    # if wget installed. download core, sh, jq, get ip
    [[ $is_wget ]] && {
        [[ ! $is_core_file ]] && download core &
        [[ ! $local_install ]] && download sh &
        [[ $jq_not_found ]] && download jq &
        get_ip
    }

    # waiting for background tasks is done
    wait

    # check background tasks status
    check_status

    # qrencode: 二维码依赖, 安装失败不影响主流程 (core.sh 会再尝试一次)
    if [[ ! $(type -P qrencode) ]]; then
        msg warn "安装二维码依赖 > qrencode"
        $cmd install -y qrencode &>/dev/null
        [[ $? != 0 ]] && {
            [[ $cmd =~ yum ]] && yum install epel-release -y &>/dev/null
            $cmd update -y &>/dev/null
            $cmd install -y qrencode &>/dev/null
        }
    fi

    # test $is_core_file
    if [[ $is_core_file ]]; then
        unzip -qo $is_core_ok -d $tmpdir/testzip &>/dev/null
        [[ $? != 0 ]] && {
            msg err "${is_core_name} 文件无法通过测试."
            exit_and_del_tmpdir
        }
        for i in ${is_core} geoip.dat geosite.dat; do
            [[ ! -f $tmpdir/testzip/$i ]] && is_file_err=1 && break
        done
        [[ $is_file_err ]] && {
            msg err "${is_core_name} 文件无法通过测试."
            exit_and_del_tmpdir
        }
    fi

    # get server ip.
    [[ ! $ip ]] && {
        msg err "获取服务器 IP 失败."
        exit_and_del_tmpdir
    }

    # create sh dir...
    mkdir -p $is_sh_dir

    # copy sh file or unzip sh zip file.
    if [[ $local_install ]]; then
        cp -rf $PWD/* $is_sh_dir
    else
        unzip -qo $is_sh_ok -d $is_sh_dir
    fi

    # 注入二维码输出 (包内已带则跳过)
    qr_patch_core $is_sh_dir

    # create core bin dir
    mkdir -p $is_core_dir/bin
    # copy core file or unzip core zip file
    if [[ $is_core_file ]]; then
        cp -rf $tmpdir/testzip/* $is_core_dir/bin
    else
        unzip -qo $is_core_ok -d $is_core_dir/bin
    fi

    # add alias
    echo "alias $is_core=$is_sh_bin" >>/root/.bashrc

    # core command
    ln -sf $is_sh_dir/$is_core.sh $is_sh_bin

    # jq
    [[ $jq_not_found ]] && mv -f $is_jq_ok /usr/bin/jq

    # chmod
    chmod +x $is_core_bin $is_sh_bin /usr/bin/jq

    # create log dir
    mkdir -p $is_log_dir

    # show a tips msg
    msg ok "生成配置文件..."

    # create systemd service
    load systemd.sh
    is_new_install=1
    install_service $is_core &>/dev/null

    # create condf dir
    mkdir -p $is_conf_dir

    load core.sh
    # create a tcp config
    add tcp
    # remove tmp dir and exit.
    exit_and_del_tmpdir ok
}

# start.
main $@
