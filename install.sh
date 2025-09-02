#!/bin/bash

# 定义主 DNS 和备用 DNS
PRIMARY_DNS="208.67.222.222"
SECONDARY_DNS="1.1.1.1"
RESOLVED_CONF="/etc/systemd/resolved.conf"
BACKUP_FILE="${RESOLVED_CONF}.bak_$(date +%Y%m%d%H%M%S)"

# 检查是否以 root 身份运行
if [[ $EUID -ne 0 ]]; then
   echo "此脚本需要 root 权限，请使用 sudo 运行。"
   exit 1
fi

echo "正在备份原始文件 ${RESOLVED_CONF} 到 ${BACKUP_FILE}..."
cp "$RESOLVED_CONF" "$BACKUP_FILE"

# 检查并修改 DNS 设置
# 首先，检查 DNS= 行是否存在
if grep -q "^DNS=" "$RESOLVED_CONF"; then
  # 如果存在，则修改它
  echo "正在修改 DNS 设置..."
  sed -i "s/^DNS=.*/DNS=${PRIMARY_DNS} ${SECONDARY_DNS}/" "$RESOLVED_CONF"
else
  # 如果不存在，则在 [Resolve] 部分下添加
  echo "正在添加 DNS 设置..."
  sed -i "/^\[Resolve\]/aDNS=${PRIMARY_DNS} ${SECONDARY_DNS}" "$RESOLVED_CONF"
fi

# 确保 FallbackDNS 行被注释掉，以避免冲突
sed -i "s/^FallbackDNS=/#FallbackDNS=/" "$RESOLVED_CONF"

echo "DNS 设置修改完成。"
echo "正在重启 systemd-resolved 服务..."
systemctl restart systemd-resolved

if [ $? -eq 0 ]; then
  echo "服务重启成功。"
  echo "新的 DNS 设置已生效，请使用 'resolvectl status' 命令进行验证。"
else
  echo "服务重启失败，请检查日志。"
fi
