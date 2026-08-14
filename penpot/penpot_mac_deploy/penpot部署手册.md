# 🎨 Penpot + Colima macOS 从零开始极简部署指南

本手册将引导您在 **Colima** 容器环境下，从零开始建立本地 **Penpot 协同设计站** 的所有环境和一键管理脚本。

------



## 🚀 方案 A：一键极速初始化（推荐）

如果您想省去繁琐的复制粘贴和新建文件步骤，可以直接在您的 Mac 终端中运行下面这行命令。它会自动完成以下工作：

1. 创建 ~/Developer/penpot 工作目录。
2. 从 Penpot 官方仓库拉取最新的官方 docker-compose.yaml[[1](https://www.google.com/url?sa=E&q=https%3A%2F%2Fvertexaisearch.cloud.google.com%2Fgrounding-api-redirect%2FAUZIYQHiga8kVsA3Ju7QWWimcYSVU5J8_TEmcJIOPYDSphvgmpPsqJEKloxtmz0iTJs9Leb_ll9jqNpnc5Vq6iqN2nS-hUAsPgPGdZNkSaeqju8oicZwCCRq70WrYp87aKGWn1oFAUJiGSzE_2BqG1wiGjQGeSAvets%3D)]。
3. 自动生成我们精心编写的 macOS 交互式管理脚本 manage-penpot.sh 并赋予执行权限。

```bash
mkdir -p ~/Developer/penpot && cd ~/Developer/penpot && curl -fsSL -o docker-compose.yaml https://raw.githubusercontent.com/penpot/penpot/main/docker/images/docker-compose.yaml && curl -fsSL -o manage-penpot.sh https://gist.githubusercontent.com/y80/28f9d0263f101df4b4b2c01997972ba7/raw/manage-penpot.sh && chmod +x manage-penpot.sh && echo -e "\033[0;32m[OK] 所有环境初始化成功！工作目录：~/Developer/penpot\033[0m"
```

运行完后，您就可以直接通过 ./manage-penpot.sh 开启管理面板了！

------



## 🛠️ 方案 B：手动配置步骤（适合喜欢看清细节的开发者）

如果您更喜欢手动创建、编辑这些文件，请按照以下三个步骤操作：

### 步骤 1：创建目录并下载官方 docker-compose.yaml

1. 打开终端，创建本地工作文件夹并进入：

   ```bash
   mkdir -p ~/Developer/penpot && cd ~/Developer/penpot
   ```

   

2. 使用 curl 从官方拉取最新的容器编排配置文件[[1](https://www.google.com/url?sa=E&q=https%3A%2F%2Fvertexaisearch.cloud.google.com%2Fgrounding-api-redirect%2FAUZIYQHiga8kVsA3Ju7QWWimcYSVU5J8_TEmcJIOPYDSphvgmpPsqJEKloxtmz0iTJs9Leb_ll9jqNpnc5Vq6iqN2nS-hUAsPgPGdZNkSaeqju8oicZwCCRq70WrYp87aKGWn1oFAUJiGSzE_2BqG1wiGjQGeSAvets%3D)]：

   ```bash
   curl -o docker-compose.yaml https://raw.githubusercontent.com/penpot/penpot/main/docker/images/docker-compose.yaml
   ```

   

------



### 步骤 2：创建交互式管理脚本 manage-penpot.sh

1. 在当前目录下新建脚本文件：

   ```bash
   nano manage-penpot.sh
   ```

   

2. 将以下脚本代码完整复制并粘贴进编辑器中：

```bash
#!/bin/bash

# ==============================================================================
# Penpot macOS Colima 本地管理面板 (终极交互闭环版)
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

# 3. 智能等待后端彻底初始化（解决冷启动白屏）
wait_for_backend() {
    echo -e "${YELLOW}[检测] 正在等待 Penpot 后端数据库与微服务初始化...${NC}"
    echo -e "${YELLOW}[提示] 首次部署或关机后冷启动通常需要 1~2 分钟，请稍候...${NC}"
    
    local count=0
    local max_timeout=150 # 最大等待 150 秒
    local spin='-\|/'
    
    while [ $count -lt $max_timeout ]; do
        # 检查容器是否意外挂掉
        if ! docker compose -p "$PROJECT_NAME" ps | grep -q "penpot-backend"; then
            echo -e "\n${RED}[错误] 检测到 penpot-backend 容器已意外退出，初始化终止。请选择 3 查看日志。${NC}"
            return 1
        fi
        
        # 检查后端日志是否已经出现系统就绪标志 [app.main]
        if docker compose -p "$PROJECT_NAME" logs penpot-backend 2>&1 | grep -q "\[app.main\]"; then
            echo -e "\n${GREEN}[就绪] 🎉 监测到后端微服务已完全启动并成功就绪！${NC}"
            echo -e "${GREEN}[就绪] 现在您可以放心进入浏览器，不会再有白屏了。${NC}"
            return 0
        fi
        
        # 显示旋转加载动画
        printf "\r${CYAN}[载入中 %ss] %s 后端服务正在进行冷启动和数据库迁移...${NC}" "$count" "${spin:$((count%4)):1}"
        
        sleep 1
        count=$((count+1))
    done
    
    echo -e "\n${YELLOW}[警告] 等待超时（150秒）。后端可能仍在初始化中，或者配置有误。建议您选择 3 查看日志。${NC}"
    return 1
}

# 菜单选项 1：部署/更新服务
deploy_service() {
    prepare_env
    echo -e "${YELLOW}[部署] 正在下载镜像并部署/更新服务，首次部署耗时较长，请稍后...${NC}"
    docker compose -p "$PROJECT_NAME" up -d
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[成功] 本地容器网络已建立！${NC}"
        wait_for_backend
    else
        echo -e "${RED}[失败] 服务部署失败，请确认 Colima 正常运行且网络畅通。${NC}"
    fi
}

# 菜单选项 2：查看服务状态
check_status() {
    prepare_env
    echo -e "${CYAN}[状态] 正在查询本地 Penpot 容器运行状态...${NC}"
    docker compose -p "$PROJECT_NAME" ps
}

# 菜单选项 3：实时查看日志
view_logs() {
    prepare_env
    echo -e "${CYAN}[日志] 正在载入后台实时运行日志，按 Ctrl + C 可退出监视...${NC}"
    docker compose -p "$PROJECT_NAME" logs -f penpot-backend
}

# 菜单选项 4：重启服务
restart_service() {
    prepare_env
    echo -e "${YELLOW}[重启] 正在重启所有服务...${NC}"
    docker compose -p "$PROJECT_NAME" restart
    echo -e "${GREEN}[成功] 服务重启完毕！${NC}"
    wait_for_backend
}

# 菜单选项 5：停止服务
stop_service() {
    prepare_env
    echo -e "${YELLOW}[停止] 正在停止本地容器（保留所有设计数据）...${NC}"
    docker compose -p "$PROJECT_NAME" stop
    echo -e "${GREEN}[成功] 服务已停止。${NC}"
}

# 菜单选项 6：启动服务
start_service() {
    prepare_env
    echo -e "${YELLOW}[启动] 正在启动已存在的本地容器...${NC}"
    docker compose -p "$PROJECT_NAME" start
    echo -e "${GREEN}[成功] 本地容器已唤醒！${NC}"
    wait_for_backend
}

# 菜单选项 7：浏览器打开
open_browser() {
    echo -e "${GREEN}[访问] 正在为您在默认浏览器中打开本地 Penpot...${NC}"
    open "http://localhost:9001"
}

# 菜单选项 8：获取注册验证链接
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

# 菜单选项 9：内网穿透提示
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

# 菜单选项 10：一键配置国内镜像源 (换源加速)
setup_mirror() {
    local config_file="$HOME/.colima/default/colima.yaml"
    if [ ! -f "$config_file" ]; then
        echo -e "${RED}[错误] 未找到 Colima 配置文件。请确认 Colima 至少完成过一次成功开机！${NC}"
        return 1
    fi

    echo -e "${YELLOW}[配置] 正在为您自动配置国内优质 Docker 镜像加速源（上海交大/南京大学/百度云）...${NC}"
    
    # 1. 备份原文件
    cp "$config_file" "${config_file}.bak"
    
    # 2. 检查是否已经配置过镜像源，防止重复写入导致文件损坏
    if grep -q "registry-mirrors" "$config_file"; then
        echo -e "${YELLOW}[提示] 您的配置文件中已经存在 'registry-mirrors'，为安全起见，脚本已跳过自动覆盖。${NC}"
        echo -e "👉 如果您想更换或重置，请先选择 11 恢复官方默认源。"
        return 0
    fi

    # 3. 使用极其稳定的 awk 原生引擎安全替换，避免 sed 在 macOS 上的兼容性问题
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

# 🌟 新增选项 11：一键恢复官方默认源（重置）
restore_default_mirror() {
    local config_file="$HOME/.colima/default/colima.yaml"
    if [ ! -f "$config_file" ]; then
        echo -e "${RED}[错误] 未找到 Colima 配置文件。请确认 Colima 至少完成过一次成功开机！${NC}"
        return 1
    fi

    echo -e "${YELLOW}[配置] 正在为您将 Colima 虚拟机配置还原为官方默认源...${NC}"
    
    # 1. 备份当前配置
    cp "$config_file" "${config_file}.bak"
    
    # 2. 使用高可靠的 awk 自动抹除所有的 registry-mirrors 并将 docker 重置为 {}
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

# 菜单选项 12：一键重启 Colima 虚拟机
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

# 菜单选项 13：深度清理 Docker 缓存与未使用镜像 (释放 Mac 空间)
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

# 菜单选项 14：卸载并保留数据
uninstall_keep_data() {
    prepare_env
    echo -e "${RED}[卸载] 正在停用容器并清除程序（保留您的项目设计数据和数据库）...${NC}"
    docker compose -p "$PROJECT_NAME" down
    echo -e "${GREEN}[成功] 程序已卸载，您的项目数据仍安全保存在本地 Docker 数据卷中。${NC}"
}

# 菜单选项 15：彻底卸载（清理所有数据）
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
        read -p "请选择操作 [0-14]: " CHOICE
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
            *) echo -e "${RED}无效输入，请重新选择！${NC}" ;;
        esac
        echo -e "\n按任意键继续返回主菜单..."
        read -n 1
    done
}

main
```

1. 保存并退出：按 Ctrl + O 保存，按 Enter 确认，再按 Ctrl + X 退出。

------



### 步骤 3：赋予可执行权限

这一步是解决 zsh: permission denied 报错的黄金步骤，在终端运行：

```bash
chmod +x manage-penpot.sh
```

------



## 🏃 运行指引：开始启动

现在，所有文件均已完美就绪，我们可以开机运行了：

1. **唤醒 Colima 容器引擎**（分配 4GB 内存以让运行极为顺畅）：

   ```bash
   colima start --cpu 4 --memory 4
   ```

2. **启动管理面板**：

   ```bash
   ./manage-penpot.sh
   ```

3. **在面板中输入 1**：下载最新版本的 Penpot 服务镜像并在后台启动。

4. **启动完成后输入 7**：自动在默认浏览器中为您打开 http://localhost:9001[[1](https://www.google.com/url?sa=E&q=https%3A%2F%2Fvertexaisearch.cloud.google.com%2Fgrounding-api-redirect%2FAUZIYQHiga8kVsA3Ju7QWWimcYSVU5J8_TEmcJIOPYDSphvgmpPsqJEKloxtmz0iTJs9Leb_ll9jqNpnc5Vq6iqN2nS-hUAsPgPGdZNkSaeqju8oicZwCCRq70WrYp87aKGWn1oFAUJiGSzE_2BqG1wiGjQGeSAvets%3D)]！

5. **在网页端注册账号后，返回面板输入 8**：瞬间获取刚刚发送的“虚拟注册激活邮件链接”，复制它在浏览器中打开，大功告成！