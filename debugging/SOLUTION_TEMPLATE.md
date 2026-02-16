# SQL Debugging Solution

## Bugs Found

### Bug 1: Wrong Currency Column in JOIN (Critical)

**Location**: Line 14 - `t.target_currency = er.source_currency`

**Problem**: The query joins on `target_currency` instead of `currency` (the source currency).

**Why it's wrong**:
- `t.currency` = the currency the transaction is IN (e.g., SEK, GBP)
- `t.target_currency` = the currency the customer wants to CONVERT TO (e.g., USD)

To convert a SEK transaction to EUR for reporting, we need the SEK→EUR rate, not the USD→EUR rate.

**Example**:
```
TXN0002: amount=25000 SEK, target_currency=USD
- Query looks for: USD→EUR rate (WRONG)
- Should look for: SEK→EUR rate (CORRECT)
```

---

### Bug 2: Duplicate Transactions (Critical)

**Problem**: The `raw_transactions` table contains multiple rows per transaction showing status history. Some transactions have multiple `completed` rows.

**Evidence** (from the data):
- TXN0019: 2 completed rows (different updated_at)
- TXN0072: 2 completed rows
- TXN0137: 2 completed rows

**Result**: These transactions are counted and summed multiple times.

---

### Bug 3: Multiple Exchange Rates Per Day (Critical)

**Problem**: Some days have multiple exchange rates for the same currency pair (intraday updates). The JOIN creates a fan-out, duplicating transactions.

**Evidence**:
- 2024-03-02: EUR/USD has 2 rates (08:00 and 14:00)
- 2024-03-03: EUR/GBP has 2 rates
- 2024-03-07: GBP/EUR has 2 rates

**Result**: A transaction on such a day gets joined to multiple rate rows, inflating the sum.

---

### Bug 4: Missing Weekend Exchange Rates

**Problem**: Exchange rates are missing for weekends (Mar 16-17, etc.), but transactions exist on those dates.

**Result**: Transactions on weekends have `NULL` exchange rates, causing:
- EUR transactions: counted correctly
- Non-EUR transactions: `amount * NULL = NULL`, excluded from SUM

---

## Fixed Query

```sql
-- First, deduplicate transactions to get only the final completed state
WITH deduplicated_transactions AS (
    SELECT
        transaction_id,
        account_id,
        amount,
        currency,
        target_currency,
        status,
        DATE(created_at) AS transaction_date,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id
            ORDER BY updated_at DESC
        ) AS rn
    FROM raw_transactions
),

-- Deduplicate exchange rates to one per day per currency pair (earliest)
deduplicated_rates AS (
    SELECT
        date AS rate_date,
        source_currency,
        target_currency,
        rate,
        ROW_NUMBER() OVER (
            PARTITION BY date, source_currency, target_currency
            ORDER BY updated_at ASC
        ) AS rn
    FROM raw_exchange_rates
),

daily_rates AS (
    SELECT rate_date, source_currency, target_currency, rate
    FROM deduplicated_rates
    WHERE rn = 1
),

-- Fill forward rates for missing dates (weekends)
rates_filled AS (
    SELECT
        t.transaction_id,
        t.transaction_date,
        t.currency,
        COALESCE(
            dr.rate,
            -- Get most recent rate before transaction date
            (SELECT dr2.rate
             FROM daily_rates dr2
             WHERE dr2.source_currency = t.currency
               AND dr2.target_currency = 'EUR'
               AND dr2.rate_date <= t.transaction_date
             ORDER BY dr2.rate_date DESC
             LIMIT 1)
        ) AS rate_to_eur
    FROM deduplicated_transactions t
    LEFT JOIN daily_rates dr
        ON t.currency = dr.source_currency
        AND dr.target_currency = 'EUR'
        AND t.transaction_date = dr.rate_date
    WHERE t.rn = 1 AND t.status = 'completed'
)

SELECT
    a.account_id,
    a.company_name,
    COUNT(*) AS transaction_count,
    ROUND(SUM(
        CASE
            WHEN t.currency = 'EUR' THEN t.amount
            ELSE t.amount * r.rate_to_eur
        END
    ), 2) AS total_volume_eur
FROM deduplicated_transactions t
JOIN raw_accounts a ON t.account_id = a.account_id
LEFT JOIN rates_filled r ON t.transaction_id = r.transaction_id
WHERE t.rn = 1
  AND t.status = 'completed'
GROUP BY a.account_id, a.company_name
ORDER BY total_volume_eur DESC;
```

---

## Summary of Fixes

| Bug | Fix Applied |
|-----|-------------|
| Wrong currency column | Changed `t.target_currency` → `t.currency` |
| Duplicate transactions | Added CTE with `ROW_NUMBER()` to get latest row per transaction_id |
| Multiple rates per day | Added CTE to deduplicate rates (keep earliest per day) |
| Missing weekend rates | Added fill-forward logic using correlated subquery |

---

## Verification

To verify the fix, compare row counts:

```sql
-- Before fix: inflated due to duplicates
SELECT COUNT(*) FROM raw_transactions WHERE status = 'completed';
-- Returns: ~140+ (includes duplicate status rows)

-- After fix: correct unique transaction count
SELECT COUNT(DISTINCT transaction_id) FROM raw_transactions WHERE status = 'completed';
-- Returns: ~130 (unique completed transactions)
```

Check a specific transaction with known duplicates:
```sql
-- TXN0019 should appear once, not twice
SELECT transaction_id, COUNT(*)
FROM raw_transactions
WHERE status = 'completed'
GROUP BY transaction_id
HAVING COUNT(*) > 1;
```
