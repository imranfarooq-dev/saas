IMAGE ?= ghcr.io/imranfarooq-dev/saas
TAG ?= latest
COMPOSE ?= docker compose

.DEFAULT_GOAL := help

.PHONY: help install generate build test lint image up down restart logs ps health deploy clean

help:
	@echo "Available targets:"
	@echo "  install    Install npm dependencies"
	@echo "  generate   Generate the Prisma client"
	@echo "  build      Compile the NestJS app (nest build)"
	@echo "  test       Run the unit test suite"
	@echo "  lint       Run ESLint"
	@echo "  image      Build the Docker image ($(IMAGE):$(TAG))"
	@echo "  up         Build and start the full stack (api, postgres, redis)"
	@echo "  down       Stop the stack and remove containers"
	@echo "  restart    Recreate the stack"
	@echo "  logs       Follow the api logs"
	@echo "  ps         Show running services"
	@echo "  health     Curl the /health endpoint"
	@echo "  deploy     Pull images and (re)start the stack"
	@echo "  clean      Stop the stack and drop volumes"

install:
	npm install

generate:
	npx prisma generate

build: generate
	npx nest build

test:
	npm test

lint:
	npm run lint

image:
	./scripts/build-image.sh $(IMAGE):$(TAG)

up:
	./scripts/up.sh

down:
	$(COMPOSE) down

restart:
	$(COMPOSE) up -d --force-recreate

logs:
	$(COMPOSE) logs -f api

ps:
	$(COMPOSE) ps

health:
	./scripts/health.sh

deploy:
	./scripts/deploy.sh

clean:
	$(COMPOSE) down -v --remove-orphans
