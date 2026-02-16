-- BROKEN QUERY: Total Transaction Volume in EUR
--
-- This query is supposed to calculate the total transaction volume in EUR
-- for each account, converting all transactions to EUR using the appropriate
-- exchange rate for the transaction date.
--
-- PROBLEM: The query produces incorrect results. Some amounts are wrong,
-- some accounts are missing, and the totals don't match what they should be.
--
-- YOUR TASK:
-- 1. Find the bug(s) in this query
-- 2. Fix the query so it produces correct results
-- 3. Document your findings in debugging/SOLUTION.md

SELECT
    a.account_id,
    a.company_name,
    COUNT(*) AS transaction_count,
    SUM(CASE
        WHEN t.currency = 'EUR' THEN t.amount
        ELSE t.amount * er.rate
    END) AS total_volume_eur
FROM raw_transactions t
JOIN raw_accounts a ON t.account_id = a.account_id
LEFT JOIN raw_exchange_rates er
    ON DATE(t.created_at) = er.date
    AND t.target_currency = er.source_currency
    AND er.target_currency = 'EUR'
WHERE t.status = 'completed'
GROUP BY a.account_id, a.company_name
ORDER BY total_volume_eur DESC;
