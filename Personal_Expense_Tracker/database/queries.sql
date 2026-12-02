-- ============================================================================
-- Personal Expense Tracker - MySQL 8.0 Query Demonstration Script
-- ============================================================================
-- Every query below uses the exact schema tables & columns:
--   transaction_types, categories, payment_methods, account_types,
--   transactions, quarantined_transactions
-- Each query includes:
--   1. Question / Problem Statement
--   2. SQL Query
--   3. Expected Output Format
--   4. Simple Explanation
-- ============================================================================

USE personal_expense_tracker;

-- ============================================================================
-- SECTION 0: DATA RECONCILIATION & INTEGRITY CHECKS
-- ============================================================================

-- Q0. Verify row counts across all tables after loading data.sql
-- Expected Output: table_name | row_count
-- Explanation: Confirms 2 types, 16 categories, 6 payment methods,
--              4 account types, 4,730 clean transactions, and 235 quarantined rows.
SELECT 'transaction_types' AS table_name, COUNT(*) AS row_count FROM transaction_types
UNION ALL
SELECT 'categories', COUNT(*) FROM categories
UNION ALL
SELECT 'payment_methods', COUNT(*) FROM payment_methods
UNION ALL
SELECT 'account_types', COUNT(*) FROM account_types
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'quarantined_transactions', COUNT(*) FROM quarantined_transactions;

-- ============================================================================
-- SECTION 1: BASIC SQL (SELECT, WHERE, ORDER BY, DISTINCT, LIMIT, BETWEEN, IN, LIKE)
-- ============================================================================

-- Q1 (SELECT, WHERE, ORDER BY, LIMIT):
-- Question: List the top 10 highest-value transactions from December 2025.
-- Expected Output: transaction_id | transaction_date | description | amount
-- Explanation: Filters transactions in December 2025 and sorts descending by amount.
SELECT
    transaction_id,
    transaction_date,
    description,
    amount
FROM transactions
WHERE transaction_date >= '2025-12-01'
  AND transaction_date <= '2025-12-31'
ORDER BY amount DESC
LIMIT 10;

-- Q2 (DISTINCT):
-- Question: Show all distinct non-null transaction descriptions recorded in the database.
-- Expected Output: description (alphabetically sorted unique descriptions)
-- Explanation: DISTINCT removes duplicate descriptions; IS NOT NULL excludes blank entries.
SELECT DISTINCT description
FROM transactions
WHERE description IS NOT NULL
ORDER BY description ASC;

-- Q3 (BETWEEN):
-- Question: Find all transactions in Q1 2025 with amounts between ₹5,000 and ₹15,000.
-- Expected Output: transaction_id | transaction_date | description | amount
-- Explanation: BETWEEN is inclusive of both boundary dates and both boundary amounts.
SELECT
    transaction_id,
    transaction_date,
    description,
    amount
FROM transactions
WHERE transaction_date BETWEEN '2025-01-01' AND '2025-03-31'
  AND amount BETWEEN 5000.00 AND 15000.00
ORDER BY transaction_date ASC, amount DESC;

-- Q4 (IN):
-- Question: Retrieve all transactions belonging to Food, Groceries, or Fuel categories.
-- Expected Output: transaction_id | transaction_date | category_name | amount
-- Explanation: Joins categories to match multiple category names cleanly using IN.
SELECT
    t.transaction_id,
    t.transaction_date,
    c.category_name,
    t.amount
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
WHERE c.category_name IN ('Food', 'Groceries', 'Fuel')
ORDER BY t.transaction_date DESC
LIMIT 20;

-- Q5 (LIKE):
-- Question: Find all transactions whose description mentions 'rent' or 'fee' (case-insensitive).
-- Expected Output: transaction_id | transaction_date | description | amount
-- Explanation: LIKE with '%' wildcards searches for substrings inside description.
SELECT
    transaction_id,
    transaction_date,
    description,
    amount
FROM transactions
WHERE description LIKE '%rent%'
   OR description LIKE '%fee%'
ORDER BY amount DESC
LIMIT 20;

-- ============================================================================
-- SECTION 2: AGGREGATE FUNCTIONS (COUNT, SUM, AVG, MIN, MAX)
-- ============================================================================

-- Q6 (COUNT, SUM, AVG, MIN, MAX):
-- Question: Display overall transaction statistics across all 4,730 valid transactions.
-- Expected Output: total_transactions | total_volume | average_amount | smallest_amount | largest_amount
-- Explanation: Summarizes transaction count, monetary sum, mean, minimum, and maximum.
SELECT
    COUNT(*) AS total_transactions,
    SUM(amount) AS total_volume,
    ROUND(AVG(amount), 2) AS average_amount,
    MIN(amount) AS smallest_amount,
    MAX(amount) AS largest_amount
FROM transactions;

-- Q7 (COUNT with NULL vs COUNT(*)):
-- Question: How many transactions have a description vs. NULL description?
-- Expected Output: total_rows | with_description | without_description
-- Explanation: COUNT(description) ignores NULLs while COUNT(*) counts every row.
SELECT
    COUNT(*) AS total_rows,
    COUNT(description) AS with_description,
    COUNT(*) - COUNT(description) AS without_description
FROM transactions;

-- ============================================================================
-- SECTION 3: GROUP BY AND HAVING
-- ============================================================================

-- Q8 (Total Income & Total Expenses):
-- Question: Calculate total transaction count and total amount separately for Income and Expenses.
-- Expected Output: type_name | transaction_count | total_amount | avg_amount
-- Explanation: Joins categories and transaction_types, then groups by type_name.
SELECT
    tt.type_name,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount) AS total_amount,
    ROUND(AVG(t.amount), 2) AS avg_amount
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
GROUP BY tt.type_name
ORDER BY total_amount DESC;

-- Q9 (Category-wise Expenses with HAVING):
-- Question: List all Expense categories whose total spending exceeds ₹500,000.
-- Expected Output: category_name | expense_count | total_expense | avg_expense
-- Explanation: WHERE filters only Expense rows before grouping; HAVING filters groups > ₹500,000.
SELECT
    c.category_name,
    COUNT(t.transaction_id) AS expense_count,
    SUM(t.amount) AS total_expense,
    ROUND(AVG(t.amount), 2) AS avg_expense
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
WHERE tt.type_name = 'Expense'
GROUP BY c.category_name
HAVING SUM(t.amount) > 500000.00
ORDER BY total_expense DESC;

-- Q10 (Payment-Method-wise Transactions):
-- Question: Show transaction count, total amount, and average amount for each payment method.
-- Expected Output: method_name | transaction_count | total_amount | avg_amount
-- Explanation: Aggregates transactions grouped by payment_methods.method_name.
SELECT
    pm.method_name,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount) AS total_amount,
    ROUND(AVG(t.amount), 2) AS avg_amount
FROM transactions t
INNER JOIN payment_methods pm ON t.payment_method_id = pm.payment_method_id
GROUP BY pm.method_name
ORDER BY total_amount DESC;

-- Q11 (Account-Type-wise Transactions):
-- Question: Show transaction count and total amount per account type having more than 400 transactions.
-- Expected Output: account_name | transaction_count | total_amount
-- Explanation: Groups by account_types.account_name and filters active accounts via HAVING.
SELECT
    atp.account_name,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount) AS total_amount
FROM transactions t
INNER JOIN account_types atp ON t.account_type_id = atp.account_type_id
GROUP BY atp.account_name
HAVING COUNT(t.transaction_id) > 400
ORDER BY total_amount DESC;

-- Q12 (Monthly Income and Expenses):
-- Question: Show monthly total Income, total Expenses, and Net Balance for all 12 months of 2025.
-- Expected Output: month_key | total_income | total_expense | net_balance
-- Explanation: Uses conditional SUM(CASE ...) grouped by YYYY-MM to compare monthly cash flow.
SELECT
    DATE_FORMAT(t.transaction_date, '%Y-%m') AS month_key,
    SUM(CASE WHEN tt.type_name = 'Income' THEN t.amount ELSE 0 END) AS total_income,
    SUM(CASE WHEN tt.type_name = 'Expense' THEN t.amount ELSE 0 END) AS total_expense,
    SUM(CASE WHEN tt.type_name = 'Income' THEN t.amount ELSE -t.amount END) AS net_balance
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
GROUP BY DATE_FORMAT(t.transaction_date, '%Y-%m')
ORDER BY month_key ASC;

-- ============================================================================
-- SECTION 4: SQL JOINS (INNER, LEFT, RIGHT, FULL OUTER JOIN VIA UNION)
-- ============================================================================

-- Q13 (INNER JOIN across all 5 normalized tables):
-- Question: Display complete human-readable details for the 15 most recent transactions.
-- Expected Output: transaction_id | transaction_date | type_name | category_name | description | amount | method_name | account_name
-- Explanation: Joins transactions with all four normalized lookup tables.
SELECT
    t.transaction_id,
    t.transaction_date,
    tt.type_name,
    c.category_name,
    t.description,
    t.amount,
    pm.method_name,
    atp.account_name
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
INNER JOIN payment_methods pm ON t.payment_method_id = pm.payment_method_id
INNER JOIN account_types atp ON t.account_type_id = atp.account_type_id
ORDER BY t.transaction_date DESC, t.transaction_id DESC
LIMIT 15;

-- Q14 (LEFT JOIN):
-- Question: List every category and its total 2025 December spending (including categories with 0 December rows).
-- Expected Output: category_name | dec_txn_count | dec_total
-- Explanation: LEFT JOIN keeps all categories even if no December transaction matches the ON condition.
SELECT
    c.category_name,
    COUNT(t.transaction_id) AS dec_txn_count,
    COALESCE(SUM(t.amount), 0.00) AS dec_total
FROM categories c
LEFT JOIN transactions t
    ON c.category_id = t.category_id
   AND t.transaction_date BETWEEN '2025-12-01' AND '2025-12-31'
GROUP BY c.category_name
ORDER BY dec_total DESC;

-- Q15 (RIGHT JOIN):
-- Question: Show every payment method and count of high-value (> ₹50,000) transactions made through it.
-- Expected Output: method_name | high_value_count | high_value_sum
-- Explanation: RIGHT JOIN preserves all payment_methods rows even when no high-value transaction matches.
SELECT
    pm.method_name,
    COUNT(t.transaction_id) AS high_value_count,
    COALESCE(SUM(t.amount), 0.00) AS high_value_sum
FROM transactions t
RIGHT JOIN payment_methods pm
    ON t.payment_method_id = pm.payment_method_id
   AND t.amount > 50000.00
GROUP BY pm.method_name
ORDER BY high_value_count DESC;

-- Q16 (FULL OUTER JOIN equivalent in MySQL using UNION):
-- Question: Compare all Transaction_IDs in transactions vs. quarantined_transactions (full audit view).
-- Expected Output: transaction_id | record_status | amount_or_raw
-- Explanation: MySQL lacks FULL OUTER JOIN syntax; LEFT JOIN UNION RIGHT JOIN simulates it cleanly.
SELECT
    t.transaction_id,
    'VALID' AS record_status,
    CAST(t.amount AS CHAR) AS amount_or_raw
FROM transactions t
LEFT JOIN quarantined_transactions q ON t.transaction_id = q.transaction_id
WHERE t.transaction_id IN ('TXN100001', 'TXN100005')
UNION
SELECT
    q.transaction_id,
    CONCAT('QUARANTINED: ', q.rejection_reason) AS record_status,
    COALESCE(q.raw_amount, 'NULL') AS amount_or_raw
FROM transactions t
RIGHT JOIN quarantined_transactions q ON t.transaction_id = q.transaction_id
LIMIT 15;

-- ============================================================================
-- SECTION 5: NESTED QUERIES (SUBQUERIES, IN/NOT IN, EXISTS/NOT EXISTS, ANY/ALL)
-- ============================================================================

-- Q17 (Single-row Subquery):
-- Question: Find all transactions whose amount is greater than the overall average transaction amount.
-- Expected Output: transaction_id | transaction_date | description | amount
-- Explanation: The scalar subquery computes AVG(amount) once and filters rows above it.
SELECT
    transaction_id,
    transaction_date,
    description,
    amount
FROM transactions
WHERE amount > (SELECT AVG(amount) FROM transactions)
ORDER BY amount DESC
LIMIT 20;

-- Q18 (Multiple-row Subquery with IN):
-- Question: Find all transactions made using digital wallet/UPI payment methods ('UPI' or 'Wallet').
-- Expected Output: transaction_id | transaction_date | amount
-- Explanation: Subquery returns multiple payment_method_id values matched via IN.
SELECT
    transaction_id,
    transaction_date,
    amount
FROM transactions
WHERE payment_method_id IN (
    SELECT payment_method_id
    FROM payment_methods
    WHERE method_name IN ('UPI', 'Wallet')
)
ORDER BY transaction_date DESC
LIMIT 20;

-- Q19 (Multiple-row Subquery with NOT IN):
-- Question: List all transactions that are NOT Income transactions.
-- Expected Output: transaction_id | transaction_date | category_id | amount
-- Explanation: Excludes every category_id tied to 'Income' in transaction_types.
SELECT
    transaction_id,
    transaction_date,
    category_id,
    amount
FROM transactions
WHERE category_id NOT IN (
    SELECT c.category_id
    FROM categories c
    INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
    WHERE tt.type_name = 'Income'
)
ORDER BY transaction_date DESC
LIMIT 20;

-- Q20 (EXISTS and NOT EXISTS):
-- Question: (a) List categories that have at least one transaction > ₹100,000 (EXISTS).
--           (b) List payment methods that have NEVER been used for a transaction > ₹100,000 (NOT EXISTS).
-- Expected Output: category_name / method_name
-- Explanation: Correlated EXISTS/NOT EXISTS checks for matching rows efficiently without duplicating output.
SELECT c.category_name AS category_with_100k_plus_txn
FROM categories c
WHERE EXISTS (
    SELECT 1
    FROM transactions t
    WHERE t.category_id = c.category_id
      AND t.amount > 100000.00
)
ORDER BY c.category_name;

SELECT pm.method_name AS payment_method_without_100k_plus_txn
FROM payment_methods pm
WHERE NOT EXISTS (
    SELECT 1
    FROM transactions t
    WHERE t.payment_method_id = pm.payment_method_id
      AND t.amount > 100000.00
)
ORDER BY pm.method_name;

-- Q21 (ANY and ALL):
-- Question: Find transactions whose amount is greater than ALL Cash transactions (or > ANY Salary income).
-- Expected Output: transaction_id | transaction_date | amount
-- Explanation: > ALL compares against every value in the subquery (effectively > MAX); > ANY means > MIN.
SELECT
    t.transaction_id,
    t.transaction_date,
    t.amount
FROM transactions t
WHERE t.amount > ALL (
    SELECT t2.amount
    FROM transactions t2
    INNER JOIN payment_methods pm ON t2.payment_method_id = pm.payment_method_id
    WHERE pm.method_name = 'Cash'
)
ORDER BY t.amount DESC;

-- ============================================================================
-- SECTION 6: ADVANCED QUERIES (CASE, DATE/STRING FUNCTIONS, CTEs, WINDOW FUNCTIONS)
-- ============================================================================

-- Q22 (CASE Statement - Spending Tier Classification):
-- Question: Classify every Expense transaction into Low (< ₹500), Medium (₹500–₹2,500),
--           High (₹2,500.01–₹10,000), or Outlier (> ₹10,000) and count each tier.
-- Expected Output: spending_tier | txn_count | tier_total_amount
-- Explanation: Uses CASE to bucket numeric amounts into analytical tiers.
SELECT
    CASE
        WHEN t.amount < 500 THEN '1. Low (< 500)'
        WHEN t.amount <= 2500 THEN '2. Medium (500 - 2500)'
        WHEN t.amount <= 10000 THEN '3. High (2500.01 - 10000)'
        ELSE '4. Outlier (> 10000)'
    END AS spending_tier,
    COUNT(*) AS txn_count,
    SUM(t.amount) AS tier_total_amount
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
WHERE tt.type_name = 'Expense'
GROUP BY spending_tier
ORDER BY spending_tier;

-- Q23 (Date Functions - Day-of-Week & Quarter Analysis):
-- Question: Analyze total expenses by day of the week across 2025.
-- Expected Output: day_of_week | expense_count | total_expense
-- Explanation: Uses DAYNAME() and DAYOFWEEK() to order results Monday through Sunday.
SELECT
    DAYNAME(t.transaction_date) AS day_of_week,
    COUNT(*) AS expense_count,
    SUM(t.amount) AS total_expense
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
WHERE tt.type_name = 'Expense'
GROUP BY DAYNAME(t.transaction_date), DAYOFWEEK(t.transaction_date)
ORDER BY ((DAYOFWEEK(t.transaction_date) + 5) % 7);

-- Q24 (String Functions):
-- Question: Format a clean display label combining uppercase transaction ID, category, and safe description.
-- Expected Output: transaction_id | summary_label | desc_length
-- Explanation: Uses CONCAT(), UPPER(), COALESCE(), and CHAR_LENGTH() while handling NULLs safely.
SELECT
    t.transaction_id,
    CONCAT(UPPER(c.category_name), ' - ', COALESCE(t.description, 'No Description')) AS summary_label,
    CHAR_LENGTH(COALESCE(t.description, '')) AS desc_length
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
ORDER BY t.transaction_date DESC
LIMIT 15;

-- Q25 (Subquery with Aggregate Function):
-- Question: Find categories whose total expense is above the average category-level total expense.
-- Expected Output: category_name | category_total
-- Explanation: Inner derived table calculates per-category totals; outer HAVING compares against their average.
SELECT
    c.category_name,
    SUM(t.amount) AS category_total
FROM transactions t
INNER JOIN categories c ON t.category_id = c.category_id
INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
WHERE tt.type_name = 'Expense'
GROUP BY c.category_name
HAVING SUM(t.amount) > (
    SELECT AVG(cat_totals.total_amt)
    FROM (
        SELECT SUM(t2.amount) AS total_amt
        FROM transactions t2
        INNER JOIN categories c2 ON t2.category_id = c2.category_id
        INNER JOIN transaction_types tt2 ON c2.transaction_type_id = tt2.transaction_type_id
        WHERE tt2.type_name = 'Expense'
        GROUP BY c2.category_id
    ) AS cat_totals
)
ORDER BY category_total DESC;

-- Q26 (CTE + Window Functions - Category Share & Ranking):
-- Question: Rank all Expense categories by total spending and show each category's percentage share.
-- Expected Output: spending_rank | category_name | total_expense | share_percent
-- Explanation: CTE aggregates expense per category; RANK() and SUM() OVER() compute rank and % share.
WITH CategoryExpenses AS (
    SELECT
        c.category_name,
        COUNT(t.transaction_id) AS txn_count,
        SUM(t.amount) AS total_expense
    FROM transactions t
    INNER JOIN categories c ON t.category_id = c.category_id
    INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
    WHERE tt.type_name = 'Expense'
    GROUP BY c.category_name
)
SELECT
    RANK() OVER (ORDER BY total_expense DESC) AS spending_rank,
    category_name,
    txn_count,
    total_expense,
    ROUND((total_expense * 100.0) / SUM(total_expense) OVER (), 2) AS share_percent
FROM CategoryExpenses
ORDER BY spending_rank;

-- Q27 (CTE + Window Function - Running Monthly Cumulative Balance & Top Transaction per Category):
-- Question: Show each month's net balance alongside the cumulative running balance across 2025.
-- Expected Output: month_key | monthly_net | cumulative_running_balance
-- Explanation: SUM(monthly_net) OVER (ORDER BY month_key) computes a year-to-date running total.
WITH MonthlyCashFlow AS (
    SELECT
        DATE_FORMAT(t.transaction_date, '%Y-%m') AS month_key,
        SUM(CASE WHEN tt.type_name = 'Income' THEN t.amount ELSE -t.amount END) AS monthly_net
    FROM transactions t
    INNER JOIN categories c ON t.category_id = c.category_id
    INNER JOIN transaction_types tt ON c.transaction_type_id = tt.transaction_type_id
    GROUP BY DATE_FORMAT(t.transaction_date, '%Y-%m')
)
SELECT
    month_key,
    monthly_net,
    SUM(monthly_net) OVER (ORDER BY month_key) AS cumulative_running_balance
FROM MonthlyCashFlow
ORDER BY month_key;

-- Q28 (Window Function - Top 2 Highest Transactions per Category):
-- Question: Find the 2 largest transactions within each Category using ROW_NUMBER().
-- Expected Output: category_name | transaction_id | transaction_date | amount | rank_in_category
-- Explanation: Partitions by category_name and orders descending by amount to pick top 2 per category.
WITH RankedTransactions AS (
    SELECT
        c.category_name,
        t.transaction_id,
        t.transaction_date,
        t.amount,
        ROW_NUMBER() OVER (
            PARTITION BY c.category_id
            ORDER BY t.amount DESC, t.transaction_id ASC
        ) AS rank_in_category
    FROM transactions t
    INNER JOIN categories c ON t.category_id = c.category_id
)
SELECT
    category_name,
    transaction_id,
    transaction_date,
    amount,
    rank_in_category
FROM RankedTransactions
WHERE rank_in_category <= 2
ORDER BY category_name ASC, rank_in_category ASC;

-- Q29 (Quarantine Audit Summary):
-- Question: Summarize the 235 quarantined records grouped by rejection reason.
-- Expected Output: rejection_reason | quarantined_count
-- Explanation: Shows exact counts for each data-quality failure preserved in quarantined_transactions.
SELECT
    rejection_reason,
    COUNT(*) AS quarantined_count
FROM quarantined_transactions
GROUP BY rejection_reason
ORDER BY quarantined_count DESC, rejection_reason ASC;
