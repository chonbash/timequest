#!/usr/bin/env bash
# Хост-оркестратор WIN-POC-010 для зашифрованной VMware Fusion ВМ.
#
# Пароли НЕ хранятся в репозитории и НЕ передаются в переписке: скрипт читает их из
# окружения, которое вы задаёте в своём терминале.
#
#   export VMPASS='пароль шифрования ВМ'
#   export GUEST_USER='Windows-админ'
#   export GUEST_PASS='его пароль'
#
# Использование:
#   ./run-vm-poc.sh snapshot   # снимок ДО любых изменений
#   ./run-vm-poc.sh discover   # состояние Tools + сбор параметров ОС (только чтение)
#   ./run-vm-poc.sh setup      # тестовое приложение, стандартный пользователь, baseline
#   ./run-vm-poc.sh tests      # 11 сценариев; требует CONSENT_APPLY=YES
#   ./run-vm-poc.sh reboot     # перезагрузка + проверка сохранения
#   ./run-vm-poc.sh restore    # откат политики
#   ./run-vm-poc.sh collect    # забрать результаты в репозиторий
#
# Никаких действий с политикой без CONSENT_APPLY=YES.
set -uo pipefail

VMRUN="${VMRUN:-/Applications/VMware Fusion.app/Contents/Public/vmrun}"
VMX="${VMX:-$HOME/Virtual Machines.localized/Windows 11 64-bit Arm.vmwarevm/Windows 11 64-bit Arm.vmx}"
HOST_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$HOST_DIR/../../../feasibility/poc-results/WIN-POC-010"
SNAP_NAME="${SNAP_NAME:-TimeQuest-pre-poc}"

need_vm() {
  [ -n "${VMPASS:-}" ] || { echo "ОШИБКА: задайте VMPASS (пароль шифрования ВМ) в окружении."; exit 2; }
  [ -x "$VMRUN" ] || { echo "ОШИБКА: vmrun не найден: $VMRUN"; exit 2; }
  [ -f "$VMX" ] || { echo "ОШИБКА: не найден vmx: $VMX"; exit 2; }
}

need_guest() {
  need_vm
  [ -n "${GUEST_USER:-}" ] && [ -n "${GUEST_PASS:-}" ] || {
    echo "ОШИБКА: задайте GUEST_USER и GUEST_PASS (локальный администратор гостя)."; exit 2; }
}

vm() { "$VMRUN" -T fusion -vp "$VMPASS" "$@"; }
guest() { "$VMRUN" -T fusion -vp "$VMPASS" -gu "$GUEST_USER" -gp "$GUEST_PASS" "$@"; }

snapshot_exists() {
  vm listSnapshots "$VMX" 2>/dev/null | grep -Fxq "$SNAP_NAME"
}

wait_tools() {
  local n=0
  while [ $n -lt 60 ]; do
    if vm checkToolsState "$VMX" 2>/dev/null | grep -qi running; then
      echo "VMware Tools: running (${n}0 c)"; return 0
    fi
    sleep 10; n=$((n+1))
  done
  echo "ОШИБКА: Tools не поднялись за 10 минут"; return 1
}

copy_in() {
  guest copyFileFromHostToGuest "$VMX" "$1" "$2" >/dev/null || { echo "ОШИБКА копирования $1"; return 1; }
}

stage() {
  echo "== подготовка каталогов в госте"
  guest runProgramInGuest "$VMX" "C:\\Windows\\System32\\cmd.exe" /c "if not exist C:\\TimeQuest\\bin mkdir C:\\TimeQuest\\bin"
  for f in TimeQuestAppLocker.ps1 Invoke-TimeQuestExpiry.ps1 collect-os-info.ps1 run-applocker-tests.ps1; do
    echo "   копирую $f"
    copy_in "$HOST_DIR/$f" "C:\\TimeQuest\\bin\\$f" || return 1
  done
}

run_ps() {
  local script="$1"; shift
  guest runProgramInGuest "$VMX" "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" \
    -NoProfile -ExecutionPolicy Bypass -File "C:\\TimeQuest\\bin\\$script" "$@"
}

cmd="${1:-help}"
case "$cmd" in
  snapshot)
    need_vm
    if snapshot_exists; then echo "Снимок '$SNAP_NAME' уже существует."; else
      echo "== создаю снимок '$SNAP_NAME'"
      vm snapshot "$VMX" "$SNAP_NAME" || exit 1
      echo "== снимки:"; vm listSnapshots "$VMX"
    fi
    ;;
  discover)
    need_guest
    echo "== состояние Tools"; vm checkToolsState "$VMX"
    echo "== снимки"; vm listSnapshots "$VMX" || true
    stage || exit 1
    echo "== сбор параметров ОС (только чтение)"
    run_ps collect-os-info.ps1 || exit 1
    guest copyFileFromGuestToHost "$VMX" "C:\\TimeQuest\\results\\os-info.json" "$HOST_DIR/os-info.json" || true
    [ -f "$HOST_DIR/os-info.json" ] && { echo "== os-info.json"; cat "$HOST_DIR/os-info.json"; }
    ;;
  setup)
    need_guest
    snapshot_exists || { echo "ОТКАЗ: сначала './run-vm-poc.sh snapshot'."; exit 3; }
    stage || exit 1
    echo "== setup (тестовое приложение, пользователь, baseline)"
    run_ps run-applocker-tests.ps1 -Phase setup || exit 1
    ;;
  tests)
    need_guest
    snapshot_exists || { echo "ОТКАЗ: нет снимка."; exit 3; }
    [ "${CONSENT_APPLY:-}" = "YES" ] || {
      echo "ОТКАЗ: изменение AppLocker-политики требует согласия. Запустите с CONSENT_APPLY=YES."; exit 4; }
    echo "== тесты (политика будет изменена; откат — './run-vm-poc.sh restore')"
    run_ps run-applocker-tests.ps1 -Phase tests -ExpirySeconds "${EXPIRY:-120}" || exit 1
    ;;
  reboot)
    need_guest
    echo "== перезагрузка гостя"
    run_ps run-applocker-tests.ps1 -Phase reboot || true
    echo "== ожидание Tools"
    sleep 20
    wait_tools || exit 1
    sleep 20
    echo "== проверка после перезагрузки"
    run_ps run-applocker-tests.ps1 -Phase afterReboot || exit 1
    ;;
  restore)
    need_guest
    echo "== откат политики"
    run_ps run-applocker-tests.ps1 -Phase restore || exit 1
    ;;
  collect)
    need_guest
    mkdir -p "$OUT_DIR"
    echo "== забираю результаты"
    for f in $(guest listDirectoryInGuest "$VMX" "C:\\TimeQuest\\results" 2>/dev/null); do
      guest copyFileFromGuestToHost "$VMX" "C:\\TimeQuest\\results\\$f" "$OUT_DIR/$f" >/dev/null 2>&1 || true
    done
    ls -la "$OUT_DIR" 2>/dev/null || echo "результатов нет"
    ;;
  *)
    sed -n '2,30p' "$0"; exit 1
    ;;
esac
