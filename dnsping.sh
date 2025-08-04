#!/bin/bash

# 公共 DNS 列表
declare -A dns_list=(
    [Google1]=8.8.8.8
    [Google2]=8.8.4.4
    [Cloudflare1]=1.1.1.1
    [Cloudflare2]=1.0.0.1
    [Quad9]=9.9.9.9
    [OpenDNS]=208.67.222.222
    [Alibaba1]=223.5.5.5
    [Alibaba2]=223.6.6.6
    [Tencnet1]=119.29.29.29
    [Tencnet2]=182.254.116.116
)

# 创建临时文件
tmpfile=$(mktemp)

echo "正在测试 DNS 延迟..."

# 逐个 ping 每个 DNS
for name in "${!dns_list[@]}"; do
    ip=${dns_list[$name]}
    echo -e "\n正在测试 $name ($ip)..."
    # 执行 ping 并实时输出
    ping -c 4 -q "$ip"
    # 提取平均延迟
    avg_time=$(ping -c 4 -q "$ip" | awk -F'/' '/^rtt/ { print $5 }')
    if [[ -n "$avg_time" ]]; then
        printf "%-15s %-15s %s\n" "$name" "$ip" "$avg_time" >> "$tmpfile"
    else
        echo "⚠️ 无法获取 $ip 的延迟数据，跳过..."
    fi
done

# 排序并显示结果
echo -e "\n📊 延迟结果："
sort -k3 -n "$tmpfile"

# 选出前两个最优 DNS
best_dns=$(sort -k3 -n "$tmpfile" | head -n 2 | awk '{print $2}')

# 备份当前 resolv.conf
cp /etc/resolv.conf /etc/resolv.conf.backup

# 写入新的 DNS
echo -e "\n⚙️ 正在设置最快的 DNS..."
{
    echo "# 自动配置生成的 DNS"
    for dns in $best_dns; do
        echo "nameserver $dns"
    done
} > /etc/resolv.conf

echo -e "\n✅ DNS 设置完成。当前 DNS："
cat /etc/resolv.conf

# 清理
rm -f "$tmpfile"
