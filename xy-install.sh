#!/bin/bash
set -e

echo "🚀 开始安装 Xray 多用户管理脚本..."

# 下载主脚本到 /usr/local/bin/xy
curl -fsSL https://raw.githubusercontent.com/你的GitHub用户名/xy-script/main/xy.sh -o /usr/local/bin/xy
chmod +x /usr/local/bin/xy

# 创建 systemd 服务
cat > /etc/systemd/system/xray-manager.service <<SERVICE
[Unit]
Description=Xray Multiuser Manager
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/xy
Restart=on-failure
WorkingDirectory=/usr/local/bin
StandardInput=tty
TTYPath=/dev/tty1

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable xray-manager.service
systemctl start xray-manager.service

echo "🎉 安装完成！现在你可以直接输入 'xy' 调出菜单。"
