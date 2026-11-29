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
├── .opencode/             # Конфигурация OpenCode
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
