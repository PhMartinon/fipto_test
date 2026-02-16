# Analytics Engineer Technical Test

Welcome to Fipto's Analytics Engineer technical assessment.

## Overview

This test evaluates your skills in **SQL**, **dbt**, **data modeling**, and **problem-solving**. You'll work with a synthetic payments dataset that mirrors real-world challenges in fintech data engineering.

**Duration:** ~1h45
**Format:** Clone this repo, complete the tasks, submit a PR
**Requirements:** Python 3.9+ (that's it — dbt is installed automatically)

---

## Quick Start

```bash
# Clone and setup (one-time)
git clone <repo-url>
cd analytics-engineer-test
make setup    # Creates venv, installs dbt-duckdb (~30 seconds)

# Load the data
make seed     # Loads CSV files into DuckDB

# You're ready! Start working on the test.
```

**Other useful commands:**
- `make run` — Run your dbt models
- `make test` — Run dbt tests
- `make help` — See all available commands

<details>
<summary>Alternative: Docker setup</summary>

If you prefer Docker:
```bash
docker build -t ae-test .
docker run -it -v $(pwd):/app ae-test bash
cd dbt_project && dbt seed
```
</details>

---

## AI Usage Policy

**AI and agentic coding tools are explicitly allowed and encouraged.**

We want to see how you leverage modern tools. In your submission, you'll document:
- Which AI tools you used (Claude, ChatGPT, Cursor, Copilot, etc.)
- Your prompts/inputs and the outputs
- How you validated and refined AI suggestions

This isn't about catching you using AI — it's about understanding your workflow and judgment.

---

## Test Structure

| Part | Duration | Focus |
|------|----------|-------|
| 1. Data Modeling | 30 min | Design a dimensional model |
| 2. dbt Implementation | 45 min | Build the models in dbt |
| 3. SQL Debugging | 30 min | Fix a broken query + explain |

---

## Part 1: Data Modeling (30 minutes)

### Context

You have 3 source tables in `data/`:
- `raw_accounts.csv` — Customer accounts
- `raw_transactions.csv` — Payment transactions
- `raw_exchange_rates.csv` — Daily currency exchange rates

### Task

Design a dimensional model to support these analytics questions:
1. What's the total transaction volume per account in EUR?
2. What's the daily transaction count by status?
3. Which accounts have the highest failure rate?

### Deliverable

<!-- GRADING NOTE: Candidates should create their data model document as docs/schema_design.md (not DATA_MODEL.md) for compatibility with our automated grading pipeline. -->
Create `docs/DATA_MODEL.md` with:
- ERD or schema diagram (can be text-based, Mermaid, or image)
- Brief explanation of your modeling decisions
- Grain of each table
- How you handle currency conversion

---

## Part 2: dbt Implementation (45 minutes)

### Task

Implement your data model using dbt in `dbt_project/`.

### Requirements

1. **Staging models** (`models/staging/`)
   - One staging model per source table
   - Clean column names, cast types appropriately
   - Handle the `HUF` (Hungarian Forint) transactions that appear in the March data — these require special rounding rules (2 decimal places)

2. **Mart models** (`models/marts/`)
   - At least one fact table
   - At least one dimension table
   - Implement currency conversion to EUR

3. **Tests & Documentation**
   - Add at least 3 dbt tests (unique, not_null, relationships, etc.)
   - Add descriptions to your models in schema.yml

### Setup

If you haven't already:
```bash
make setup   # One-time: creates venv with dbt
make seed    # Loads CSV data into DuckDB
```

Then iterate on your models:
```bash
make run     # Run dbt models
make test    # Run dbt tests
```

---

## Part 3: SQL Debugging (30 minutes)

### Context

A colleague wrote a query to calculate total transaction amounts in EUR. It's producing wrong results.

### Task

1. Open `debugging/broken_query.sql`
2. Find the bug(s)
3. Fix the query
4. **Most importantly:** Explain what was wrong and why it caused incorrect results

### Deliverable

Create `debugging/SOLUTION.md` with:
- What the bug was
- Why it caused wrong results
- Your fixed query
- How you verified the fix

---

## Submission

1. Complete all tasks in your forked repo
2. Fill out `SUBMISSION_TEMPLATE.md` with your AI usage documentation
3. Open a Pull Request to this repo
4. Include in PR description:
   - Time spent (be honest, no penalty for going over)
   - Any assumptions you made
   - What you'd improve with more time

---

## Evaluation Criteria

We're looking for:

| Criteria | What we assess |
|----------|----------------|
| **Data Modeling** | Appropriate grain, clear relationships, handles complexity |
| **SQL Skills** | Correct logic, readable code, efficient patterns |
| **dbt Practices** | Good project structure, meaningful tests, documentation |
| **Problem Solving** | Clear debugging explanation, systematic approach |
| **AI Collaboration** | Effective prompting, critical evaluation of suggestions |

---

## Questions?

If something is unclear, document your assumption and proceed. Real-world data engineering often requires making reasonable assumptions.

Good luck!
