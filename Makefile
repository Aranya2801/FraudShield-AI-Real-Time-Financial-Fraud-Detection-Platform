# ============================================================
# FraudShield AI — Project Makefile
# ============================================================
# Usage:
#   make help          — show all available commands
#   make setup         — full local setup
#   make start         — start all services
#   make test          — run full test suite
#   make train         — train models on synthetic data
# ============================================================

.PHONY: help setup install start stop restart logs test test-unit test-api \
        test-ml lint format type-check security-scan \
        init-db migrate seed-db load-sample-data \
        train train-gnn train-autoencoder evaluate \
        generate-data download-data \
        docker-build docker-push docker-up docker-down \
        k8s-deploy k8s-status k8s-logs \
        clean clean-models clean-data clean-all \
        docs-serve report benchmark

SHELL := /bin/bash
PYTHON := python3
PIP := pip3
DOCKER_COMPOSE := docker compose
KUBECTL := kubectl
NAMESPACE := fraud-detection
VERSION := 2.5.0

# Colors
RED    := \033[0;31m
GREEN  := \033[0;32m
YELLOW := \033[0;33m
BLUE   := \033[0;34m
PURPLE := \033[0;35m
CYAN   := \033[0;36m
NC     := \033[0m

# ─── Help ──────────────────────────────────────────────────────────────────────
help: ## Show this help message
	@echo ""
	@echo "$(PURPLE)╔══════════════════════════════════════════════════════════╗$(NC)"
	@echo "$(PURPLE)║          🛡️  FraudShield AI — Make Commands              ║$(NC)"
	@echo "$(PURPLE)╚══════════════════════════════════════════════════════════╝$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  $(CYAN)%-28s$(NC) %s\n", $$1, $$2}' | \
		sort
	@echo ""

# ─── Setup ─────────────────────────────────────────────────────────────────────
setup: ## Full local development environment setup
	@echo "$(BLUE)🚀 Setting up FraudShield AI development environment...$(NC)"
	@$(MAKE) install
	@$(MAKE) create-dirs
	@$(MAKE) copy-env
	@$(MAKE) docker-up
	@sleep 10
	@$(MAKE) init-db
	@$(MAKE) seed-db
	@$(MAKE) generate-data
	@echo "$(GREEN)✅ Setup complete! Access the platform:$(NC)"
	@echo "   Dashboard:  http://localhost:3000"
	@echo "   API Docs:   http://localhost:8000/docs"
	@echo "   MLflow:     http://localhost:5000"
	@echo "   Grafana:    http://localhost:3001"
	@echo "   Kafka UI:   http://localhost:8080"

install: ## Install Python and Node.js dependencies
	@echo "$(BLUE)📦 Installing dependencies...$(NC)"
	@$(PIP) install --upgrade pip wheel setuptools
	@$(PIP) install -r requirements.txt
	@cd frontend && npm ci --frozen-lockfile
	@$(PIP) install pre-commit
	@pre-commit install
	@echo "$(GREEN)✅ Dependencies installed$(NC)"

install-dev: ## Install development-only dependencies
	@$(PIP) install -r requirements-dev.txt
	@cd frontend && npm install

create-dirs: ## Create necessary local directories
	@mkdir -p data/{raw,processed,samples} \
	          models \
	          logs \
	          reports \
	          notebooks/{research,eda,experiments}
	@echo "$(GREEN)✅ Directories created$(NC)"

copy-env: ## Copy example .env file
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo "$(YELLOW)⚠️  .env created from .env.example — please update secrets$(NC)"; \
	else \
		echo "$(GREEN)✅ .env already exists$(NC)"; \
	fi

# ─── Docker ────────────────────────────────────────────────────────────────────
docker-up: ## Start all services with Docker Compose
	@echo "$(BLUE)🐳 Starting Docker services...$(NC)"
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml up -d
	@echo "$(GREEN)✅ Services started$(NC)"
	@$(MAKE) docker-status

docker-down: ## Stop all Docker services
	@echo "$(YELLOW)🛑 Stopping Docker services...$(NC)"
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml down

docker-restart: ## Restart all Docker services
	@$(MAKE) docker-down
	@$(MAKE) docker-up

docker-status: ## Show Docker service status
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml ps

docker-logs: ## Tail logs from all services
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml logs -f

docker-logs-api: ## Tail API logs only
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml logs -f api

docker-build: ## Build all Docker images
	@echo "$(BLUE)🔨 Building Docker images...$(NC)"
	@docker build -f deployment/docker/Dockerfile.api \
		-t fraudshield/api:$(VERSION) \
		-t fraudshield/api:latest \
		./src
	@docker build -f deployment/docker/Dockerfile.frontend \
		--build-arg NEXT_PUBLIC_API_URL=http://localhost:8000 \
		-t fraudshield/frontend:$(VERSION) \
		-t fraudshield/frontend:latest \
		./frontend
	@echo "$(GREEN)✅ Images built$(NC)"

docker-push: ## Push Docker images to registry
	@docker push fraudshield/api:$(VERSION)
	@docker push fraudshield/api:latest
	@docker push fraudshield/frontend:$(VERSION)
	@docker push fraudshield/frontend:latest

start: docker-up ## Alias for docker-up

stop: docker-down ## Alias for docker-down

restart: docker-restart ## Alias for docker-restart

logs: docker-logs ## Alias for docker-logs

# ─── Database ──────────────────────────────────────────────────────────────────
init-db: ## Initialize database schema
	@echo "$(BLUE)🗄️  Initializing database...$(NC)"
	@cd src && alembic upgrade head
	@echo "$(GREEN)✅ Database initialized$(NC)"

migrate: ## Run pending database migrations
	@cd src && alembic upgrade head

migrate-create: ## Create a new migration (usage: make migrate-create NAME=add_fraud_rings)
	@cd src && alembic revision --autogenerate -m "$(NAME)"

seed-db: ## Seed database with initial data
	@$(PYTHON) scripts/setup/seed_database.py

load-sample-data: ## Load sample transactions into the database
	@echo "$(BLUE)📊 Loading sample data...$(NC)"
	@$(PYTHON) scripts/data/load_sample_data.py --count 10000
	@echo "$(GREEN)✅ Sample data loaded$(NC)"

# ─── Data ──────────────────────────────────────────────────────────────────────
generate-data: ## Generate synthetic transaction dataset (100K records)
	@echo "$(BLUE)🏭 Generating synthetic dataset...$(NC)"
	@$(PYTHON) scripts/data/generate_synthetic.py \
		--num-transactions 100000 \
		--fraud-rate 0.02 \
		--output data/processed/synthetic_100k.parquet
	@echo "$(GREEN)✅ Synthetic data generated$(NC)"

generate-data-large: ## Generate large synthetic dataset (1M records)
	@$(PYTHON) scripts/data/generate_synthetic.py \
		--num-transactions 1000000 \
		--fraud-rate 0.02 \
		--output data/processed/synthetic_1m.parquet

download-data: ## Download all Kaggle datasets (requires KAGGLE_KEY)
	@echo "$(BLUE)📥 Downloading datasets...$(NC)"
	@$(PYTHON) scripts/data/download_datasets.py --dataset all
	@echo "$(GREEN)✅ Datasets downloaded$(NC)"

list-datasets: ## List available datasets
	@$(PYTHON) scripts/data/download_datasets.py --list

# ─── Training ──────────────────────────────────────────────────────────────────
train: ## Train full ensemble on synthetic data
	@echo "$(BLUE)🧠 Training AdaptiveEnsemble...$(NC)"
	@$(PYTHON) -m ml.training.train_ensemble \
		--dataset data/processed/synthetic_100k.parquet \
		--experiment-name "fraud-detection-v$(VERSION)" \
		--n-folds 5 \
		--hpo-trials 30 \
		--mlflow-uri http://localhost:5000
	@echo "$(GREEN)✅ Training complete$(NC)"

train-full: ## Train on full dataset with 100 HPO trials
	@$(PYTHON) -m ml.training.train_ensemble \
		--dataset data/processed/synthetic_1m.parquet \
		--experiment-name "fraud-detection-full-v$(VERSION)" \
		--n-folds 5 \
		--hpo-trials 100 \
		--mlflow-uri http://localhost:5000

train-gnn: ## Train HeteroFraud-GNN separately
	@echo "$(BLUE)🕸️  Training HeteroFraud-GNN...$(NC)"
	@$(PYTHON) -m ml.training.train_gnn \
		--dataset data/processed/synthetic_100k.parquet \
		--epochs 50 \
		--hidden-channels 256 \
		--num-layers 3 \
		--heads 8
	@echo "$(GREEN)✅ GNN training complete$(NC)"

train-autoencoder: ## Train Deep Autoencoder for anomaly detection
	@echo "$(BLUE)🔬 Training Deep Autoencoder...$(NC)"
	@$(PYTHON) -m ml.training.train_autoencoder \
		--dataset data/processed/synthetic_100k.parquet \
		--epochs 100 \
		--latent-dim 32
	@echo "$(GREEN)✅ Autoencoder training complete$(NC)"

evaluate: ## Evaluate all models on test set
	@$(PYTHON) -m ml.evaluation.evaluate \
		--test-data data/processed/synthetic_100k.parquet \
		--output reports/evaluation_report.json
	@echo "$(GREEN)✅ Evaluation complete — see reports/evaluation_report.json$(NC)"

# ─── Testing ───────────────────────────────────────────────────────────────────
test: ## Run full test suite with coverage
	@echo "$(BLUE)🧪 Running test suite...$(NC)"
	@pytest tests/ \
		--cov=src \
		--cov-report=term-missing \
		--cov-report=html:reports/coverage \
		--cov-fail-under=80 \
		-v \
		--tb=short \
		-x
	@echo "$(GREEN)✅ Tests complete$(NC)"

test-unit: ## Run unit tests only
	@pytest tests/unit/ -v --tb=short -x

test-api: ## Run API integration tests
	@pytest tests/api/ -v --tb=short

test-ml: ## Run ML model tests
	@pytest tests/unit/ml/ -v --tb=short

test-load: ## Run load tests with Locust
	@echo "$(BLUE)⚡ Running load tests (60s)...$(NC)"
	@locust -f tests/load/locustfile.py \
		--host http://localhost:8000 \
		--headless \
		--users 100 \
		--spawn-rate 10 \
		--run-time 60s \
		--html reports/load_test_report.html
	@echo "$(GREEN)✅ Load test complete — see reports/load_test_report.html$(NC)"

test-watch: ## Run tests in watch mode (re-runs on file change)
	@ptw tests/ -- -v --tb=short

# ─── Code Quality ──────────────────────────────────────────────────────────────
lint: ## Run all linters
	@echo "$(BLUE)🔍 Running linters...$(NC)"
	@flake8 src/ tests/ --max-line-length 100 --extend-ignore E203,W503
	@cd frontend && npm run lint
	@echo "$(GREEN)✅ Linting passed$(NC)"

format: ## Auto-format code (Python + TypeScript)
	@echo "$(BLUE)✨ Formatting code...$(NC)"
	@black src/ tests/
	@isort src/ tests/
	@cd frontend && npx prettier --write "**/*.{ts,tsx,js,jsx,json,css}"
	@echo "$(GREEN)✅ Code formatted$(NC)"

format-check: ## Check formatting without modifying files
	@black --check src/ tests/
	@isort --check-only src/ tests/

type-check: ## Run type checking (mypy + tsc)
	@echo "$(BLUE)🔎 Running type checks...$(NC)"
	@mypy src/api/ src/ml/ --ignore-missing-imports
	@cd frontend && npm run type-check
	@echo "$(GREEN)✅ Type checks passed$(NC)"

security-scan: ## Run security vulnerability scans
	@echo "$(BLUE)🔐 Running security scans...$(NC)"
	@bandit -r src/ -ll --exit-zero
	@safety check --full-report
	@cd frontend && npm audit --audit-level=high
	@echo "$(GREEN)✅ Security scan complete$(NC)"

pre-commit: ## Run pre-commit hooks on all files
	@pre-commit run --all-files

# ─── Kubernetes ────────────────────────────────────────────────────────────────
k8s-deploy: ## Deploy to Kubernetes (production)
	@echo "$(BLUE)☸️  Deploying to Kubernetes...$(NC)"
	@$(KUBECTL) apply -k deployment/kubernetes/overlays/prod/
	@$(KUBECTL) rollout status deployment/fraudshield-api -n $(NAMESPACE)
	@echo "$(GREEN)✅ Deployed to Kubernetes$(NC)"

k8s-deploy-dev: ## Deploy to Kubernetes (development)
	@$(KUBECTL) apply -k deployment/kubernetes/overlays/dev/

k8s-status: ## Show Kubernetes deployment status
	@$(KUBECTL) get pods,svc,ingress -n $(NAMESPACE)

k8s-logs: ## Tail Kubernetes API logs
	@$(KUBECTL) logs -f deployment/fraudshield-api -n $(NAMESPACE) --all-containers

k8s-shell: ## Open shell in API pod
	@$(KUBECTL) exec -it deployment/fraudshield-api -n $(NAMESPACE) -- /bin/bash

k8s-rollback: ## Rollback to previous Kubernetes deployment
	@$(KUBECTL) rollout undo deployment/fraudshield-api -n $(NAMESPACE)

# ─── Monitoring ────────────────────────────────────────────────────────────────
drift-report: ## Generate model drift report
	@$(PYTHON) -m mlops.monitoring.drift_report \
		--reference-data data/processed/synthetic_100k.parquet \
		--output reports/drift_report.html
	@echo "$(GREEN)✅ Drift report: reports/drift_report.html$(NC)"

benchmark: ## Run inference performance benchmark
	@echo "$(BLUE)⚡ Running performance benchmark...$(NC)"
	@$(PYTHON) scripts/benchmark/inference_benchmark.py \
		--iterations 1000 \
		--batch-sizes 1,10,100,1000
	@echo "$(GREEN)✅ Benchmark complete$(NC)"

# ─── Reports & Docs ────────────────────────────────────────────────────────────
report: ## Generate HTML evaluation report
	@$(PYTHON) scripts/reporting/generate_report.py \
		--output reports/fraud_detection_report.html
	@echo "$(GREEN)✅ Report: reports/fraud_detection_report.html$(NC)"

docs-serve: ## Serve documentation locally
	@mkdocs serve --dev-addr localhost:8001

docs-build: ## Build documentation site
	@mkdocs build --clean

# ─── Cleanup ───────────────────────────────────────────────────────────────────
clean: ## Clean Python cache files
	@find . -type f -name "*.pyc" -delete
	@find . -type d -name "__pycache__" -delete
	@find . -type d -name ".pytest_cache" -delete
	@find . -type d -name ".mypy_cache" -delete
	@find . -name "*.egg-info" -exec rm -rf {} + 2>/dev/null || true
	@echo "$(GREEN)✅ Cache cleaned$(NC)"

clean-models: ## Remove downloaded/trained model files
	@rm -rf models/*.joblib models/*.pt models/*.pkl
	@echo "$(YELLOW)⚠️  Models removed$(NC)"

clean-data: ## Remove processed data files (keeps raw)
	@rm -rf data/processed/*.parquet data/processed/*.csv
	@echo "$(YELLOW)⚠️  Processed data removed$(NC)"

clean-docker: ## Remove Docker containers and volumes
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml down -v
	@docker system prune -f
	@echo "$(YELLOW)⚠️  Docker resources cleaned$(NC)"

clean-all: clean clean-data clean-docker ## Full cleanup (careful!)
	@echo "$(RED)⚠️  Full cleanup complete$(NC)"

# ─── Utilities ─────────────────────────────────────────────────────────────────
version: ## Show current version
	@echo "FraudShield AI v$(VERSION)"

env-check: ## Check environment variables and dependencies
	@$(PYTHON) scripts/setup/check_env.py

kafka-topics: ## List all Kafka topics
	@docker exec fraudshield-kafka kafka-topics \
		--bootstrap-server localhost:9092 --list

kafka-reset: ## Reset Kafka consumer group offsets (use with caution)
	@docker exec fraudshield-kafka kafka-consumer-groups \
		--bootstrap-server localhost:9092 \
		--group fraudshield-detection-workers \
		--reset-offsets --to-latest --all-topics --execute

redis-cli: ## Open Redis CLI
	@docker exec -it fraudshield-redis redis-cli \
		-a fraudshield_redis_secret

psql: ## Open PostgreSQL CLI
	@docker exec -it fraudshield-postgres psql \
		-U fraudshield -d fraudshield

jupyter: ## Open JupyterLab
	@echo "$(BLUE)📓 JupyterLab: http://localhost:8888 (token: fraudshield)$(NC)"
	@$(DOCKER_COMPOSE) -f deployment/docker/docker-compose.full.yml \
		up -d jupyter

mlflow-ui: ## Open MLflow UI
	@echo "$(BLUE)📊 MLflow: http://localhost:5000$(NC)"
	@open http://localhost:5000 2>/dev/null || xdg-open http://localhost:5000

grafana: ## Open Grafana dashboard
	@echo "$(BLUE)📈 Grafana: http://localhost:3001 (admin/admin)$(NC)"
	@open http://localhost:3001 2>/dev/null || xdg-open http://localhost:3001

open: ## Open all web UIs
	@$(MAKE) --no-print-directory mlflow-ui
	@$(MAKE) --no-print-directory grafana
	@open http://localhost:3000 2>/dev/null || true
	@open http://localhost:8000/docs 2>/dev/null || true

# Default target
.DEFAULT_GOAL := help
