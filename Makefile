.PHONY: setup seed run test clean help

VENV := .venv
PYTHON := $(VENV)/bin/python
DBT := $(VENV)/bin/dbt
DBT_DIR := dbt_project

help:
	@echo "Analytics Engineer Technical Test"
	@echo ""
	@echo "Setup:"
	@echo "  make setup     Create virtualenv and install dbt"
	@echo ""
	@echo "dbt commands:"
	@echo "  make seed      Load CSV data into DuckDB"
	@echo "  make run       Run dbt models"
	@echo "  make test      Run dbt tests"
	@echo "  make docs      Generate dbt documentation"
	@echo ""
	@echo "Utilities:"
	@echo "  make clean     Remove virtualenv and dbt artifacts"
	@echo "  make shell     Open DuckDB shell with data"

# Setup virtualenv and install dependencies
setup:
	@echo "Creating virtual environment..."
	python3 -m venv $(VENV)
	@echo "Installing dependencies..."
	$(VENV)/bin/pip install --upgrade pip
	$(VENV)/bin/pip install -r requirements.txt
	@echo ""
	@echo "✓ Setup complete!"
	@echo ""
	@echo "Next steps:"
	@echo "  make seed   # Load the CSV data"
	@echo "  make run    # Run your dbt models"

# Load seed data
seed:
	cd $(DBT_DIR) && ../$(DBT) deps
	cd $(DBT_DIR) && ../$(DBT) seed

# Run dbt models
run:
	cd $(DBT_DIR) && ../$(DBT) run

# Run dbt tests
test:
	cd $(DBT_DIR) && ../$(DBT) test

# Generate documentation
docs:
	cd $(DBT_DIR) && ../$(DBT) docs generate
	cd $(DBT_DIR) && ../$(DBT) docs serve

# Debug dbt setup
debug:
	cd $(DBT_DIR) && ../$(DBT) debug

# Open DuckDB shell
shell:
	$(VENV)/bin/python -c "import duckdb; db = duckdb.connect('$(DBT_DIR)/target/dev.duckdb'); print('Connected to DuckDB. Tables:'); print(db.execute('SHOW TABLES').fetchall())"

# Clean up
clean:
	rm -rf $(VENV)
	rm -rf $(DBT_DIR)/target
	rm -rf $(DBT_DIR)/dbt_packages
	rm -rf $(DBT_DIR)/logs
	rm -f $(DBT_DIR)/*.duckdb
	rm -f $(DBT_DIR)/*.duckdb.wal
