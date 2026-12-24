#!/usr/bin/env bash
# WEBOS-POC-001, часть 2: удержание запрета (W-2 + W-3).
#
# Цикл: определить активное приложение -> если это цель, закрыть -> записать время.
# Замеряет, сколько секунд ребёнок тратит на повторный запуск, и сколько закрытий
# удаётся сделать за окно наблюдения. Это ответ на вопрос «можно ли удержать запрет».
#
# Запуск (на ТВ или через ares-novacom):
#   sh webos-enforce-test.sh youtube.leanback.v4 600
set -u

TARGET="${1:-youtube.leanback.v4}"
DURATION="${2:-600}"          # секунды наблюдения
INTERVAL="${3:-3}"            # период опроса
CLOSED=0
RELAUNCH=0
LAST_CLOSE=0
END=$(( $(date +%s) + DURATION ))

echo "target=$TARGET duration=${DURATION}s interval=${INTERVAL}s"
echo "start_epoch=$(date +%s)"

while [ "$(date +%s)" -lt "$END" ]; do
  now=$(date +%s)
  fg=$(luna-send -n 1 -f luna://com.webos.applicationManager/getForegroundAppInfo '{}' 2>&1)
  app=$(echo "$fg" | sed -n 's/.*"appId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)

  if [ "$app" = "$TARGET" ]; then
    if [ "$LAST_CLOSE" -ne 0 ]; then
      RELAUNCH=$((RELAUNCH+1))
      echo "$(date +%s) relaunch_detected after $((now-LAST_CLOSE))s"
    fi
    luna-send -n 1 -f luna://com.webos.applicationManager/close "{\"id\":\"$TARGET\"}" >/dev/null 2>&1 \
      || luna-send -n 1 -f luna://com.webos.applicationManager/dev/closeByAppId "{\"id\":\"$TARGET\"}" >/dev/null 2>&1
    CLOSED=$((CLOSED+1))
    LAST_CLOSE=$now
    echo "$now closed (n=$CLOSED)"
  else
    LAST_CLOSE=0
  fi
  sleep "$INTERVAL"
done

echo "closed=$CLOSED relaunches=$RELAUNCH window=${DURATION}s"
if [ "$CLOSED" -gt 0 ]; then
  echo "RESULT: закрытие работает; удержание = цикл опроса. Оцените, приемлемо ли это для семьи."
else
  echo "RESULT: цель не была активна или getForegroundAppInfo/close недоступны — смотрите availability-скрипт."
fi
