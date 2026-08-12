#!/bin/bash
# 屏幕录制监控钩子 (macOS)
# 原理: macOS 每次屏幕录制 (含已授权应用) 都会向 tccd 打 TCC 权限事件,
#       通过 log stream 订阅 kTCCServiceScreenCapture 事件实时捕获发起者。
# 用法:
#   ./screen_record_monitor.sh            # 前台运行 (Ctrl+C 停止)
#   nohup ./screen_record_monitor.sh &    # 后台常驻
#   日志: ~/screen-recording-monitor.log
# 查看: tail -f ~/screen-recording-monitor.log
LOG="$HOME/screen-recording-monitor.log"
touch "$LOG"
echo "=== 屏幕录制监控启动 $(date '+%F %T') ===" >> "$LOG"

log stream --style compact \
  --predicate 'subsystem == "com.apple.TCC"' 2>/dev/null |
while IFS= read -r line; do
  # 只处理屏幕录制相关事件 (权限请求/归属/结果)
  case "$line" in
    *kTCCServiceScreenCapture*|*AUTHREQ_ATTRIBUTION*|*AUTHREQ_RESULT*)
      ts=$(echo "$line" | awk '{print $1, $2}')
      echo "$line" >> "$LOG"
      case "$line" in
        *AUTHREQ_ATTRIBUTION*)
          req=$(echo "$line" | grep -oE 'requesting=\{[^}]*' | sed 's/requesting=//;s/{//' | head -1)
          resp=$(echo "$line" | grep -oE 'responsible=\{[^}]*' | sed 's/responsible=//;s/{//' | head -1)
          echo "[$ts] 🔴 录屏请求: 发起=$req | 责任应用=$resp" | tee -a "$LOG"
          ;;
        *AUTHREQ_RESULT*)
          av=$(echo "$line" | grep -oE 'authValue=[0-9]+' | cut -d= -f2)
          case "$av" in
            2) result="允许(已有权限)";;
            3) result="拒绝";;
            *) result="状态=$av";;
          esac
          echo "[$ts] ✅ 授权结果: $result" | tee -a "$LOG"
          ;;
      esac
      ;;
  esac
done
