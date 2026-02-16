# Optional: Docker-based setup for candidates who prefer containers
#
# Build:  docker build -t ae-test .
# Run:    docker run -it -v $(pwd):/app ae-test bash
#
# Inside container:
#   cd dbt_project
#   dbt seed
#   dbt run

FROM python:3.11-slim

WORKDIR /app

# Install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy project files
COPY . .

# Set working directory to dbt project
WORKDIR /app/dbt_project

# Default command
CMD ["bash"]
