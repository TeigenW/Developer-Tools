#!/bin/bash

# ==============================================================================
# Penpot macOS Colima 本地管理面板 (极简静默自愈版)
# ==============================================================================

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # 无颜色

TARGET_DIR="$HOME/Developer/penpot"
PROJECT_NAME="penpot"

# 1. 检查 Colima 状态
check_docker() {
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}[错误] 您的 Mac 未安装 Docker 命令行工具！${NC}"
        return 1
    fi
    if ! docker info &> /dev/null; then
        echo -e "${RED}[错误] 本地 Docker 引擎未运行！${NC}"
        echo -e "${YELLOW}[提示] 请先在终端中执行：colima start --cpu 4 --memory 4 启动容器引擎。${NC}"
        return 1
    fi
    return 0
}

# 2. 确保环境就绪
prepare_env() {
    mkdir -p "$TARGET_DIR"
    cd "$TARGET_DIR" || exit 1
}

# 🌟 极简静默补丁：后台静默检测并自动应用 ui.css 修复
apply_css_patch() {
    sleep 1.5
    # 强制建立软链接，完全重定向到空以实现静默
    docker compose -p "$PROJECT_NAME" exec -u root penpot-frontend ln -sf /var/www/app/css/main.css /var/www/app/css/ui.css >/dev/null 2>&1
}

# 🌟 极简进度条：单行刷新，就绪后完美覆盖
wait_for_backend() {
    local count=0
    local max_timeout=150
    local spin='-\|/'

    while [ $count -lt $max_timeout ]; do
        # 检查容器是否意外挂掉
        if ! docker compose -p "$PROJECT_NAME" ps | grep -q "penpot-backend"; then
            echo -e "\n${RED}[错误] 检测到后台容器异常退出，请选择 3 查看日志。${NC}"
            return 1
        fi

        # 核心检测：一旦后端就绪
        if docker compose -p "$PROJECT_NAME" logs penpot-backend 2>&1 | grep -q "app.main"; then
            # 清除当前行加载状态
            printf "\r%s\r" "                                                                                "
            echo -e "${GREEN}[就绪] 🎉 本地服务已成功启动并完全就绪！${NC}"
            return 0
        fi

        # 单行刷新动态加载点
        printf "\r${CYAN}[%s] 正在进行服务初始化与数据连接... (%ss)${NC}" "${spin:$((count%4)):1}" "$count"

        sleep 1
        count=$((count+1))
    done

    echo -e "\n${YELLOW}[警告] 等待超时。建议您选择 3 查看实时日志。${NC}"
    return 1
}

# 菜单选项 1：部署/更新服务
deploy_service() {
    prepare_env
    echo -e "${YELLOW}[部署] 正在下载镜像并部署/更新服务，请稍候...${NC}"
    docker compose -p "$PROJECT_NAME" up -d >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        apply_css_patch   # 静默修复 404 Bug
        wait_for_backend  # 极简单行加载检测
    else
        echo -e "${RED}[失败] 服务部署失败，请确认 Colima 正常运行且网络畅通。${NC}"
    fi
}

# 查看服务状态
check_status() {
    prepare_env
    echo -e "${CYAN}[状态] 正在查询本地 Penpot 容器运行状态...${NC}"
    docker compose -p "$PROJECT_NAME" ps
}

# 实时查看日志
view_logs() {
    prepare_env
    echo -e "${CYAN}[日志] 正在载入后台实时运行日志，按 Ctrl + C 可退出监视...${NC}"
    docker compose -p "$PROJECT_NAME" logs -f penpot-backend
}

# 重启服务
restart_service() {
    prepare_env
    echo -e "${YELLOW}[重启] 正在重启所有服务...${NC}"
    docker compose -p "$PROJECT_NAME" restart >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        apply_css_patch   # 静默修复 404 Bug
        wait_for_backend
    fi
}

# 停止服务
stop_service() {
    prepare_env
    echo -e "${YELLOW}[停止] 正在停止本地容器（保留所有设计数据）...${NC}"
    docker compose -p "$PROJECT_NAME" stop >/dev/null 2>&1
    echo -e "${GREEN}[成功] 服务已停止。${NC}"
}

# 启动服务
start_service() {
    prepare_env
    echo -e "${YELLOW}[启动] 正在启动已存在的本地容器...${NC}"
    docker compose -p "$PROJECT_NAME" start >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        apply_css_patch   # 静默修复 404 Bug
        wait_for_backend
    fi
}

# 浏览器打开
open_browser() {
    echo -e "${GREEN}[访问] 正在为您在默认浏览器中打开本地 Penpot...${NC}"
    open "http://localhost:9001"
}

# 获取注册验证链接
get_activation_link() {
    prepare_env
    echo -e "${CYAN}[检索] 正在从后台日志中检索未激活的确认链接...${NC}"
    LINKS=$(docker compose -p "$PROJECT_NAME" logs penpot-backend 2>/dev/null | grep -oE "http://localhost:9001/confirmation/[a-zA-Z0-9-]+" | uniq)

    if [ -n "$LINKS" ]; then
        echo -e "${GREEN}[成功] 找到以下注册验证链接，请复制并在浏览器打开：${NC}"
        echo -e "${BLUE}${LINKS}${NC}"
    else
        echo -e "${YELLOW}[提示] 未在日志中检索到激活链接。请确认您已经在本地页面提交了新账号注册。${NC}"
    fi
}

# 内网穿透提示
tunnel_tips() {
    echo -e "${PURPLE}=================================================${NC}"
    echo -e "       💻 前端远程协作：让局域网外成员访问您的 Penpot"
    echo -e "${PURPLE}=================================================${NC}"
    echo -e "因为服务部署在您本地的 localhost，如果想让同事或客户远程访问，可使用以下方案："
    echo -e ""
    echo -e "方案 A：使用 localtunnel (极简，免注册)"
    echo -e "  1. 在 Mac 上运行安装：${CYAN}npm install -g localtunnel${NC}"
    echo -e "  2. 启动穿透隧道：${CYAN}lt --port 9001${NC}"
    echo -e ""
    echo -e "方案 B：使用 Cloudflare Tunnel (稳定、安全、免费)"
    echo -e "  1. 安装客户端：${CYAN}brew install cloudflare/cloudflare/cloudflared${NC}"
    echo -e "  2. 运行映射：${CYAN}cloudflared tunnel --url http://localhost:9001${NC}"
    echo -e ""
    echo -e "运行上述任意命令后，终端会输出一个 ${BLUE}https://xxx.localtunnel.me${NC} 的公网网址，将其分享即可协作！"
    echo -e "================================================="
}

# 换源加速
setup_mirror() {
    local config_file="$HOME/.colima/default/colima.yaml"
    if [ ! -f "$config_file" ]; then
        echo -e "${RED}[错误] 未找到 Colima 配置文件。请确认 Colima 至少完成过一次成功开机！${NC}"
        return 1
    fi

    echo -e "${YELLOW}[配置] 正在为您自动配置国内优质 Docker 镜像加速源（上海交大/南京大学/百度云）...${NC}"

    cp "$config_file" "${config_file}.bak"

    if grep -q "registry-mirrors" "$config_file"; then
        echo -e "${YELLOW}[提示] 您的配置文件中已经存在 'registry-mirrors'。${NC}"
        echo -e "👉 如果您想更换或重置，请先选择 11 恢复官方默认源。"
        return 0
    fi

    awk '
    /^docker: \{\}/ {
        print "docker:"
        print "  registry-mirrors:"
        print "    - https://docker.mirrors.sjtug.sjtu.edu.cn"
        print "    - https://docker.nju.edu.cn"
        print "    - https://mirror.baidubce.com"
        next
    }
    { print }
    ' "${config_file}.bak" > "$config_file"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[成功] 镜像源已成功写入 Colima 配置文件中！${NC}"
        echo -e "${YELLOW}[重要] 镜像源需要虚拟机重启方可生效，请稍后选择 12 重启虚拟机。${NC}"
    else
        echo -e "${RED}[错误] 写入失败，原配置文件已从备份文件恢复。${NC}"
        cp "${config_file}.bak" "$config_file"
    fi
}

# 恢复默认源
restore_default_mirror() {
    local config_file="$HOME/.colima/default/colima.yaml"
    if [ ! -f "$config_file" ]; then
        echo -e "${RED}[错误] 未找到 Colima 配置文件。请确认 Colima 至少完成过一次成功开机！${NC}"
        return 1
    fi

    echo -e "${YELLOW}[配置] 正在为您将 Colima 虚拟机配置还原为官方默认源...${NC}"

    cp "$config_file" "${config_file}.bak"

    awk '
    /^docker:/ {
        print "docker: {}"
        skip = 1
        next
    }
    /^  registry-mirrors:/ { skip = 1; next }
    /^    -/ { if (skip == 1) next }
    { skip = 0; print }
    ' "${config_file}.bak" > "$config_file"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[成功] 镜像配置已成功重置为官方默认源！${NC}"
        echo -e "${YELLOW}[重要] 需要重启虚拟机方可应用默认源，请稍后选择 12 重启虚拟机。${NC}"
    else
        echo -e "${RED}[错误] 还原失败，原配置文件已恢复。${NC}"
        cp "${config_file}.bak" "$config_file"
    fi
}

# 重启虚拟机
restart_colima() {
    echo -e "${YELLOW}[重启] 正在停止本地 Colima 虚拟机...${NC}"
    colima stop
    echo -e "${YELLOW}[重启] 正在以调优配置（4核4G）重新唤醒虚拟机...${NC}"
    colima start --cpu 4 --memory 4
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[成功] Colima 虚拟机重启成功！已加载最新配置。${NC}"
    else
        echo -e "${RED}[错误] 虚拟机启动失败，请打开 Docker Desktop 手动查看异常。${NC}"
    fi
}

# 深度清理缓存
clean_docker_cache() {
    echo -e "${RED}⚠️【磁盘释放】此操作将深度清理 Docker 产生的无用构建缓存、死容器和无标签的垃圾镜像！${NC}"
    echo -e "该操作非常安全，它绝对不会删除您正在运行的容器和您的 Penpot 本地设计数据。"
    read -p "您确定要执行深度清理以释放 Mac 存储空间吗？(输入 yes 确认): " CONFIRM_CLEAN
    if [ "$CONFIRM_CLEAN" = "yes" ]; then
        echo -e "${YELLOW}[清理] 正在为您扫描并执行深度磁盘释放...${NC}"
        docker system prune -af --volumes
        echo -e "${GREEN}[成功] 磁盘空间释放完毕！您的 Mac 变得更轻快了。${NC}"
    else
        echo -e "${YELLOW}[取消] 操作已取消。${NC}"
    fi
}

# 卸载并保留数据
uninstall_keep_data() {
    prepare_env
    echo -e "${RED}[卸载] 正在停用容器并清除程序（保留您的项目设计数据和数据库）...${NC}"
    docker compose -p "$PROJECT_NAME" down
    echo -e "${GREEN}[成功] 程序已卸载，您的项目数据仍安全保存在本地 Docker 数据卷中。${NC}"
}

# 彻底卸载
uninstall_deep() {
    prepare_env
    echo -e "${RED}⚠️【警告】此操作将删除所有本地容器和数据库、以及您的全部设计项目！且无法恢复！${NC}"
    read -p "您确定要彻底清除全部数据吗？(输入 yes 确认): " CONFIRM
    if [ "$CONFIRM" = "yes" ]; then
        echo -e "${RED}[清理] 正在彻底清除所有容器、镜像和本地数据卷...${NC}"
        docker compose -p "$PROJECT_NAME" down -v
        echo -e "${GREEN}[成功] 本地所有 Penpot 组件及项目数据已完全抹除。${NC}"
    else
        echo -e "${YELLOW}[取消] 操作已取消。${NC}"
    fi
}

# 主循环
show_menu() {
    clear
    echo -e "${BLUE}=================================================${NC}"
    echo -e "        🎨 Penpot macOS Colima 本地管理面板       "
    echo -e "        当前工作目录: $TARGET_DIR"
    echo -e "${BLUE}=================================================${NC}"
    echo -e " ${GREEN}常用操作：${NC}"
    echo -e "  1) 部署 / 更新 Penpot"
    echo -e "  2) 查看服务运行状态"
    echo -e "  3) 查看后台实时日志"
    echo -e "  4) 重启 Penpot 服务"
    echo -e "  5) 停止 Penpot 服务"
    echo -e "  6) 启动 Penpot 服务"
    echo -e "  7) 浏览器中打开 Penpot"
    echo -e "  8) 获取注册激活确认链接"
    echo -e " ${PURPLE}运维与开发：${NC}"
    echo -e "  9) 本地内网穿透 / 远程协作配置提示"
    echo -e "  10) 配置 Docker 国内镜像源 (加速下载)"
    echo -e "  11) 恢复 Docker 官方默认源 (重置配置) ✨"
    echo -e "  12) 一键重启 Colima 虚拟机 (应用配置)"
    echo -e "  13) 深度清理 Docker 缓存 (释放磁盘空间)"
    echo -e "  14) 卸载程序（保留本地项目数据）"
    echo -e "  15) 彻底卸载（删除程序 + 抹除项目数据）"
    echo -e "  0) 退出面板"
    echo -e "${BLUE}=================================================${NC}"
}

# 主入口
main() {
    if ! check_docker; then
        exit 1
    fi
    prepare_env

    while true; do
        show_menu
        read -p "请选择操作 [0-15]: " CHOICE
        case $CHOICE in
            1) deploy_service ;;
            2) check_status ;;
            3) view_logs ;;
            4) restart_service ;;
            5) stop_service ;;
            6) start_service ;;
            7) open_browser ;;
            8) get_activation_link ;;
            9) tunnel_tips ;;
            10) setup_mirror ;;
            11) restore_default_mirror ;;
            12) restart_colima ;;
            13) clean_docker_cache ;;
            14) uninstall_keep_data ;;
            15) uninstall_deep ;;
            0) echo "感谢使用，再见！"; exit 0 ;;
            *) echo -e "${RED}无效输入，重新选择！${NC}" ;;
        esac
        echo -e "\n按任意键继续返回主菜单..."
        read -n 1
    done
}

main
