#!/bin/bash
# Debian 10+ Xray VLESS Reality 多用户管理脚本

CONFIG_FILE="/usr/local/etc/xray/config.json"
USER_FILE="/usr/local/etc/xray/users.txt"

PORT=443
DOMAIN="learn.microsoft.com"
PRIVATE_KEY="替换为你的私钥"
PUBLIC_KEY="替换为你的公钥"
SHORTID="替换为你的ShortID"
FINGERPRINT="random"
SPIDERX=""

install_xray() {
    apt update
    apt install -y curl wget sudo jq net-tools lsof
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install --version v25.10.15
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install-geodata
    cat > $CONFIG_FILE <<-JSON
{
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": ${PORT},
      "protocol": "vless",
      "settings": { "clients": [] },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "dest": "${DOMAIN}:443",
          "serverNames": ["${DOMAIN}"],
          "privateKey": "${PRIVATE_KEY}",
          "shortIds": ["${SHORTID}"]
        }
      }
    }
  ],
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "block" }
  ]
}
JSON
    touch $USER_FILE
    systemctl restart xray
    echo "✅ Xray 安装完成"
}

add_user() {
    read -p "请输入用户名: " username
    uuid=$(cat /proc/sys/kernel/random/uuid)
    echo "$username $uuid" >> $USER_FILE
    jq --arg uuid "$uuid" --arg username "$username" \
       '.inbounds[0].settings.clients += [{"id":$uuid,"flow":"xtls-rprx-vision","email":$username}]' \
       $CONFIG_FILE > tmp.json && mv tmp.json $CONFIG_FILE
    systemctl restart xray
    ip=$(curl -s4 ifconfig.co || curl -s6 ifconfig.co)
    vless_url="vless://${uuid}@${ip}:${PORT}?flow=xtls-rprx-vision&encryption=none&type=tcp&security=reality&sni=${DOMAIN}&fp=${FINGERPRINT}&pbk=${PUBLIC_KEY}&sid=${SHORTID}&spx=${SPIDERX}#${username}"
    echo "✅ 用户 $username 已新增"
    echo "🔗 链接: $vless_url"
    echo "$username $uuid $vless_url" >> $USER_FILE
}

delete_user() {
    read -p "请输入要删除的用户名: " username
    uuid=$(grep "^$username " $USER_FILE | awk '{print $2}')
    [ -z "$uuid" ] && echo "❌ 用户不存在" && return
    sed -i "/^$username /d" $USER_FILE
    jq --arg uuid "$uuid" '.inbounds[0].settings.clients |= map(select(.id != $uuid))' \
       $CONFIG_FILE > tmp.json && mv tmp.json $CONFIG_FILE
    systemctl restart xray
    echo "✅ 用户 $username 已删除"
}

list_users() { cat $USER_FILE; }

menu() {
    while true; do
        echo "-------------------------"
        echo "1) 安装/初始化 Xray"
        echo "2) 新增用户（自动生成链接）"
        echo "3) 删除用户"
        echo "4) 查看用户列表"
        echo "5) 退出"
        read -p "请选择操作: " choice
        case $choice in
            1) install_xray ;;
            2) add_user ;;
            3) delete_user ;;
            4) list_users ;;
            5) exit ;;
            *) echo "输入错误" ;;
        esac
    done
}
menu
