#!/usr/bin/env bash
# WEBOS-POC-001, часть 1: проверка ДОСТУПНОСТИ каждого системного интерфейса.
# Запускать на телевизоре по SSH (Developer Mode) или через ares-novacom:
#   ares-novacom --device tv --run "sh /tmp/webos-availability.sh"
#
# Ничего не меняет: только запросы. root/прошивка не затрагиваются.
set -u

PASS=0; FAIL=0

check() {
  local uri="$1"; shift
  local payload="$1"; shift
  local label="$1"
  local out
  out=$(luna-send -n 1 -f "$uri" "$payload" 2>&1)
  if echo "$out" | grep -q '"returnValue":true' || echo "$out" | grep -q '"appId"' \
     || echo "$out" | grep -q '"apps"' || echo "$out" | grep -q '"running"' \
     || echo "$out" | grep -q '"modelName"'; then
    echo "OK    $label  <- $uri"
    PASS=$((PASS+1))
  else
    echo "FAIL  $label  <- $uri"
    echo "      ответ: $(echo "$out" | head -c 300)"
    FAIL=$((FAIL+1))
  fi
}

echo "== Доступность интерфейсов webOS =="
check "luna://com.webos.service.tv.systemproperty/getSystemInfo" \
      '{"keys":["modelName","firmwareVersion","sdkVersion"]}' "systemproperty.getSystemInfo"
check "luna://com.webos.applicationManager/listApps" '{"subscribe":false}' "applicationManager.listApps"
check "luna://com.webos.applicationManager/running" '{}' "applicationManager.running"
check "luna://com.webos.applicationManager/getForegroundAppInfo" '{}' "applicationManager.getForegroundAppInfo"
check "luna://com.webos.service.devmode/getDevMode" '{}' "devmode.getDevMode (имя сервиса уточнить)"
check "luna://com.webos.applicationManager/launch" '{"id":"com.webos.app.settings"}' "applicationManager.launch"

echo
echo "ИТОГО: доступно $PASS, недоступно $FAIL"
echo "Если getForegroundAppInfo недоступен — мягкий контроль невозможен, фиксируем UNSUPPORTED."
echo "Если close недоступен, но getForegroundAppInfo доступен — можно только наблюдать."
