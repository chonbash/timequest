.PHONY: help init up down logs test lint clean

help: ## Показать список команд
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-12s %s\n", $$1, $$2}'

init: ## Инициализировать окружение (скопировать .env.example в .env)
	@test -f .env || cp .env.example .env 2>/dev/null || echo "Нет .env.example — пропускаю"

up: ## Поднять локальное окружение (Docker Compose)
	docker compose up -d

down: ## Остановить локальное окружение
	docker compose down

logs: ## Показать логи контейнеров
	docker compose logs -f

test: ## Запустить тесты
	@echo "TODO: добавить команды тестов"

lint: ## Запустить линтеры
	@echo "TODO: добавить команды линтеров"

clean: ## Очистить артефакты сборки
	rm -rf dist build coverage
	docker compose down -v --remove-orphans
