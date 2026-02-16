# Data Model Design

## Entity Relationship Diagram

```mermaid
erDiagram
    dim_accounts ||--o{ fct_transactions : "has"
    dim_dates ||--o{ fct_transactions : "transaction_date"
    dim_exchange_rates ||--o{ fct_transactions : "currency_conversion"

    dim_accounts {
        string account_id PK
        string company_name
        string account_currency
        timestamp created_at
        string status
        boolean is_valid_account
    }

    dim_dates {
        date date_key PK
        int year
        int month
        int day
        int day_of_week
        string day_name
        boolean is_weekend
    }

    dim_exchange_rates {
        string rate_id PK
        date rate_date
        string source_currency
        string target_currency
        decimal rate
        timestamp valid_from
        timestamp valid_to
    }

    fct_transactions {
        string transaction_id PK
        string account_id FK
        date transaction_date FK
        decimal amount_original
        string source_currency
        string target_currency
        decimal amount_eur
        string final_status
        timestamp created_at
        timestamp completed_at
        int processing_time_minutes
    }
```

## Text-Based Schema Diagram

```
┌─────────────────────┐       ┌──────────────────────────────┐
│    dim_accounts     │       │      fct_transactions        │
├─────────────────────┤       ├──────────────────────────────┤
│ account_id (PK)     │◄──────│ account_id (FK)              │
│ company_name        │       │ transaction_id (PK)          │
│ account_currency    │       │ transaction_date (FK)        │
│ created_at          │       │ amount_original              │
│ status              │       │ source_currency              │
│ is_valid_account    │       │ target_currency              │
└─────────────────────┘       │ amount_eur                   │
                              │ final_status                 │
┌─────────────────────┐       │ created_at                   │
│     dim_dates       │       │ completed_at                 │
├─────────────────────┤       │ processing_time_minutes      │
│ date_key (PK)       │◄──────│                              │
│ year                │       └──────────────────────────────┘
│ month               │
│ day                 │       ┌──────────────────────────────┐
│ day_of_week         │       │     dim_exchange_rates       │
│ day_name            │       ├──────────────────────────────┤
│ is_weekend          │       │ rate_id (PK)                 │
└─────────────────────┘       │ rate_date                    │
                              │ source_currency              │
                              │ target_currency              │
                              │ rate                         │
                              │ valid_from                   │
                              │ valid_to                     │
                              └──────────────────────────────┘
```

## Modeling Decisions

### 1. Transaction Deduplication Strategy

The raw transactions table contains multiple rows per transaction representing status history (pending → processing → completed).

**Decision**: Create a deduplicated fact table that keeps only the **final state** of each transaction.
- Use `ROW_NUMBER()` partitioned by `transaction_id`, ordered by `updated_at DESC` to get the latest status
- Calculate `processing_time_minutes` as the difference between first and last `updated_at`

### 2. Orphan Transaction Handling

Some transactions reference accounts that don't exist (ACC999, ACC888, ACC777, ACC666, ACC555, ACC444).

**Decision**: Include these transactions in the fact table but:
- Add `is_valid_account` flag to dim_accounts (always TRUE for real accounts)
- Create a "Unknown Account" placeholder in dim_accounts for orphans
- This preserves transaction data while allowing filtering in analysis

### 3. Exchange Rate Selection

The exchange rate table has multiple rates per day for some currency pairs (intraday updates).

**Decision**: Use the **earliest rate of the day** (morning rate at 08:00) for consistency:
- Most transactions occur during business hours
- Using a consistent daily rate ensures reproducible calculations
- Alternative approach: Use the rate closest to transaction time (more complex, adds latency)

### 4. Currency Conversion to EUR

For transactions not already in EUR, we need to convert using exchange rates.

**Conversion Logic**:
```
IF source_currency = 'EUR':
    amount_eur = amount_original
ELSE:
    amount_eur = amount_original * rate_to_eur
```

Where `rate_to_eur` is looked up from exchange_rates where:
- `source_currency` matches transaction currency
- `target_currency` = 'EUR'
- `date` matches transaction date

**Missing Rate Handling**: For weekends/holidays with no rates, use the most recent available rate (LAST_VALUE with IGNORE NULLS or similar fill-forward logic).

## Table Grain

| Table | Grain | Description |
|-------|-------|-------------|
| `dim_accounts` | One row per account | Each account_id appears exactly once |
| `dim_dates` | One row per calendar day | Covers the full date range of transactions |
| `dim_exchange_rates` | One row per currency pair per day | Deduplicated to daily morning rate |
| `fct_transactions` | One row per transaction | Deduplicated to final transaction state |

## Analytics Questions Mapping

### Q1: Total transaction volume per account in EUR
```sql
SELECT
    a.account_id,
    a.company_name,
    SUM(t.amount_eur) as total_volume_eur
FROM fct_transactions t
JOIN dim_accounts a ON t.account_id = a.account_id
WHERE t.final_status = 'completed'
GROUP BY a.account_id, a.company_name
ORDER BY total_volume_eur DESC
```

### Q2: Daily transaction count by status

```sql
SELECT
    t.transaction_date,
    t.final_status,
    COUNT(*) as transaction_count
FROM fct_transactions t
GROUP BY t.transaction_date, t.final_status
ORDER BY t.transaction_date, t.final_status
```



### Q3: Accounts with highest failure rate

```sql
SELECT
    a.account_id,
    a.company_name,
    COUNT(*) as total_transactions,
    SUM(CASE WHEN t.final_status = 'failed' THEN 1 ELSE 0 END) as failed_count,
    ROUND(100.0 * SUM(CASE WHEN t.final_status = 'failed' THEN 1 ELSE 0 END) / COUNT(*), 2) as failure_rate_pct
FROM fct_transactions t
JOIN dim_accounts a ON t.account_id = a.account_id
WHERE a.is_valid_account = TRUE
GROUP BY a.account_id, a.company_name
HAVING COUNT(*) >= 2  -- Minimum transactions for meaningful rate
ORDER BY failure_rate_pct DESC
```
