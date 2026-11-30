# TimeQuest

TimeQuest — проект по управлению временем и цифровым окружением: бэкенд, клиентские приложения, интеграции с домашним устройством и исследовательская часть.

## Структура репозитория

```
timequest/
├── apps/                  # Приложения
│   ├── backend/           # Серверная часть API
│   ├── web/               # Веб-клиент
│   ├── ios/               # iOS-клиент
│   ├── macos/             # macOS-клиент
│   └── windows/           # Windows-клиент
├── packages/              # Переиспользуемые пакеты
│   ├── contracts/         # Контракты API и событий
│   ├── policies/          # Политики доступа и правил
│   ├── schemas/           # Схемы данных
│   └── test-fixtures/     # Тестовые данные
├── integrations/          # Интеграции с внешними системами
│   ├── home-assistant/    # Home Assistant
│   ├── network/           # Сетевые устройства
│   ├── smart-tv/          # Умные телевизоры
│   └── consoles/          # Игровые консоли
├── infrastructure/        # Инфраструктура
│   ├── docker/            # Docker-конфигурация
│   ├── nginx/             # Конфигурация Nginx
│   └── monitoring/        # Мониторинг и алертинг
├── tests/                 # Тесты
│   ├── integration/       # Интеграционные тесты
│   ├── e2e/               # Сквозные тесты
│   ├── security/          # Тесты безопасности
│   └── resilience/        # Тесты отказоустойчивости
├── research/              # Исследования
│   ├── feasibility/       # Анализ осуществимости
│   ├── evidence/          # Данные и доказательства
│   └── poc/               # Proof-of-Concept
├── docs/                  # Документация
│   ├── architecture/      # Архитектура
│   ├── adr/               # Architecture Decision Records
│   ├── api/               # Документация API
│   └── operations/        # Эксплуатация
├── _bmad/                 # BMAD-конфигурация
├── _bmad-output/          # Артефакты BMAD
├── .agents/               # Навыки BMAD для универсальных агентов (.agents/skills)
├── .claude/               # Навыки BMAD для Claude Code (.claude/skills)
├── .opencode/             # Конфигурация OpenCode (+ команды BMAD)
├── .github/               # GitHub-конфигурация
├── AGENTS.md              # Инструкции для агентов
├── README.md              # Этот файл
├── Makefile               # Команды разработки
├── .gitignore             # Исключения Git
└── compose.yaml           # Docker Compose
```

## Начало работы

```bash
# Клонирование
git clone <repo-url> && cd timequest

# Проверка доступных команд
make help
```

## Статус проекта

Phase 0 (Technical Feasibility Study) **закрыта** решением владельца со статусом **CONDITIONAL GO**.
Фундаментальных технических блокеров для MVP не найдено; неполностью выполненные критерии приняты
владельцем как риск перехода и не переклассифицированы в подтверждённые.

- Решение и принятые пробелы: [`research/feasibility/22-feasibility-decision.md`](research/feasibility/22-feasibility-decision.md)
- Независимое ревью: [`research/feasibility/21-independent-review.md`](research/feasibility/21-independent-review.md)
- Передача в BMAD: [`research/feasibility/23-bmad-handover.md`](research/feasibility/23-bmad-handover.md)

Следующий этап — **BMAD Analysis и Product Discovery**. Окончательный технологический стек и
архитектура на этом этапе не утверждаются.

## BMAD

В проект установлен [BMAD Method](https://bmadcode.com/) v6.12.4 (модуль BMad Method, `bmm`).

- **Конфигурация**: `_bmad/config.toml` и `_bmad/config.user.toml` генерируются установщиком; командные оверрайды — `_bmad/custom/config.toml`, личные — `_bmad/custom/config.user.toml` (в git не попадает).
- **Артефакты**: `_bmad-output/planning-artifacts/` (brief, PRD, архитектура, UX, эпики) и `_bmad-output/implementation-artifacts/` (спринты, истории, ревью, ретроспективы).
- **Навыки `bmad-*`**: OpenCode (`.opencode/commands`), Claude Code (`.claude/skills`), универсальные агенты и Cursor (`.agents/skills`).
- **Параметры**: проект `timequest`, обращение к пользователю `chonbash`, язык общения агентов и BMAD-документов — English.

Начало работы: запустите агент из корня проекта и вызовите навык `bmad-help` — он подскажет текущее состояние и следующий шаг.

Переустановка или обновление (ответы установщика сохраняются как значения по умолчанию):

```bash
npx bmad-method@latest install --directory . --modules bmm \
  --tools opencode,codex,claude-code,cursor \
  --user-name chonbash --communication-language English \
  --document-output-language English --set core.project_name=timequest \
  --no-shims --yes
```

Требуются Node.js и Python 3.11+ (скрипты BMAD запускаются через `uv run`).
