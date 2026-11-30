#!/usr/bin/env bash
# WEBOS-POC-001 — проба возможностей webOS TV через Developer Mode (без root и без прошивки).
#
# Запуск: на телевизоре по SSH (после include Developer Mode) или с Mac через:
#   ares-novacom --device tv --run "sh /media/developer/apps/usr/palm/applications/<id>/probe.sh"
#
# Все команды только читают состояние или закрывают приложение. Ничего не устанавливается
# в системные разделы, прошивка не модифицируется.
set -u

luna() {
  # $1 = URI, $2 = payload
  echo "=== $1 $2"
  luna-send -n 1 -f "$1" "$2" 2>&1 | head -c 2000
  echo
}

echo "## 1. Идентификация телевизора"
luna "luna://com.webos.service.tv.systemproperty/getSystemInfo" \
     '{"keys":["modelName","modelYear","sdkVersion","firmwareVersion","boardType","UHD","displayResolution"]}'

echo "## 2. Версия webOS"
luna "luna://com.webos.service.update/getCurrentSWInformation" '{}'

echo "## 3. Установленные приложения (для поиска appId YouTube/игр)"
luna "luna://com.webos.applicationManager/listApps" '{"subscribe":false}'

echo "## 4. Активное (foreground) приложение — ключевая операция"
luna "luna://com.webos.applicationManager/getForegroundAppInfo" '{}'

echo "## 5. Запущенные приложения"
luna "luna://com.webos.applicationManager/running" '{}'

echo "## 6. Закрытие приложения: документированный метод"
luna "luna://com.webos.applicationManager/close" '{"id":"youtube.leanback.v4"}'

echo "## 7. Закрытие приложения: dev-метод (только Developer Mode)"
luna "luna://com.webos.applicationManager/dev/closeByAppId" '{"id":"youtube.leanback.v4"}'

echo "## 8. Состояние Developer Mode (имя сервиса уточнить на устройстве)"
luna "luna://com.webos.service.devmode/getDevMode" '{}'

echo
echo "Запишите для каждой команды: вернула ли она результат, за сколько секунд,"
echo "и что произошло с приложением на экране."
