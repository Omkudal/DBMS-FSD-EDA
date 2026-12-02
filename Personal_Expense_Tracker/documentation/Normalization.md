# Part 3: Step-by-Step Database Normalization (UNF to BCNF)

This document walks through the complete normalization of `personal_expense_tracker_messy_5000.csv` from **Unnormalized Form (UNF)** through **Boyce-Codd Normal Form (BCNF)** using real rows from the dataset.

---

## Step 1: Unnormalized Form (UNF)

### 1. Before Normalization Table
Raw CSV structure (`Raw_Transactions_UNF`):

| Transaction_ID | Date | Transaction_Type | Category | Description | Amount | Payment_Method | Account_Type |
|---|---|---|---|---|---|---|---|
| `TXN100001` | `2025-09-21` | `Expense` | `Shopping` | `Clothing` | `1336.51` | `UPI` | ` savings ` |
| `TXN100005` | `2025-04-23` | `Expense` | `Groceries` | `` | `"₹1,200"` | `UPI` | `Savings` |
| `TXN102134` | `2025-01-18` | `Income` | `gift` | `Birthday gift` | `1775.8` | `UPI` | `Savings` |
| `TXN102134` | `2025-01-18` | `Income` | `gift` | `Birthday gift` | `1775.8` | `UPI` | `Savings` |

### 2. Identified Problems
- **No Unique Primary Key:** `35` exact duplicate rows (e.g., `TXN102134`) prevent unique row identification.
- **Non-Atomic / Formatted Values:** `Amount` contains mixed formatting (`"₹1,200"` combines currency symbol, comma separator, and numeric value).
- **Redundancy & Anomalies:**
  - *Insertion Anomaly:* Cannot define a new category (e.g., `Utilities`) or payment method without inserting a fake transaction.
  - *Update Anomaly:* Renaming `"Net Banking"` to `"Online Banking"` would require updating hundreds of rows; missing even one causes inconsistency.
  - *Deletion Anomaly:* Deleting all transactions of a rare category removes the only record that such a category existed.

### 3. Functional Dependencies
None enforced at this stage due to duplicate rows and uncleaned attributes.

### 4. Transformation to 1NF
1. Remove the `35` exact duplicate rows (`Transaction_ID` becomes unique across all remaining records).
2. Quarantine the `235` rows with missing/invalid required fields (`Date`, `Transaction_Type`, `Category`, `Amount`, `Payment_Method`, `Account_Type`) so every domain constraint holds.
3. Convert `Amount` (`"₹1,200"` -> `1200.00`) into an atomic numeric value, standardize dates (`YYYY-MM-DD`), trim whitespace, standardize text casing/typos, and represent missing `Description` as SQL `NULL`.
4. Define `Transaction_ID` as the Primary Key.

### 5. After Normalization Table (`Transactions_1NF`)

| Transaction_ID (PK) | Date | Transaction_Type | Category | Description | Amount | Payment_Method | Account_Type |
|---|---|---|---|---|---|---|---|
| `TXN100001` | `2025-09-21` | `Expense` | `Shopping` | `Clothing` | `1336.51` | `UPI` | `Savings` |
| `TXN100005` | `2025-04-23` | `Expense` | `Groceries` | `NULL` | `1200.00` | `UPI` | `Savings` |
| `TXN102134` | `2025-01-18` | `Income` | `Gift` | `Birthday gift` | `1775.80` | `UPI` | `Savings` |

### 6. Reason for Transformation
Every column now contains a single atomic value, there are no repeating groups, row order does not matter, and `Transaction_ID` uniquely identifies every record. Thus, `Transactions_1NF` satisfies **1NF**.

---

## Step 2: Second Normal Form (2NF)

### 1. Before Normalization Table
`Transactions_1NF (Transaction_ID [PK], Date, Transaction_Type, Category, Description, Amount, Payment_Method, Account_Type)`

### 2. Identified Problem Check
A table in 1NF violates 2NF **only if** it has a **composite primary key** and at least one non-key attribute depends on only *part* of that composite key (partial dependency).

### 3. Functional Dependencies
- `Transaction_ID -> Date, Transaction_Type, Category, Description, Amount, Payment_Method, Account_Type`
- `Category -> Transaction_Type`

### 4. Decomposition Process
- The candidate key is `{Transaction_ID}`, which is a **single-column primary key**.
- A single-attribute primary key has no proper non-empty subset, so **no partial dependency can exist**.
- Therefore, no decomposition is performed at Step 2.

### 5. After Normalization Table (`Transactions_2NF`)
Identical to `Transactions_1NF`:
`Transactions_2NF (Transaction_ID [PK], Date, Transaction_Type, Category, Description, Amount, Payment_Method, Account_Type)`

### 6. Reason
Because `Transaction_ID` is a single-column primary key, every non-key attribute is fully functionally dependent on the entire primary key. Thus, the relation is already in **2NF** without artificial splitting.

---

## Step 3: Third Normal Form (3NF)

### 1. Before Normalization Table
`Transactions_2NF (Transaction_ID [PK], Date, Transaction_Type, Category, Description, Amount, Payment_Method, Account_Type)`

### 2. Identified Problem
1. **Transitive Dependency:** `Transaction_ID -> Category` and `Category -> Transaction_Type`. Here, `Transaction_Type` is a non-key attribute determined by another non-key attribute (`Category`), which violates 3NF.
   - *Anomaly example:* In `Transactions_2NF`, storing both `Category = 'Rent'` and `Transaction_Type = 'Expense'` in 408 rows risks inconsistent edits (e.g., changing one row to `'Income'` while keeping `'Rent'`).
2. **Repeated Categorical Domains:** Repeating string values for `Payment_Method` and `Account_Type` across 4,730 rows causes insertion/update/deletion anomalies for master reference data. Separating them into lookup tables with surrogate primary keys creates a clean relational design.

### 3. Functional Dependencies
- `Transaction_ID -> Date, Category, Description, Amount, Payment_Method, Account_Type`
- `Category -> Transaction_Type`

### 4. Decomposition Process
1. Extract `Transaction_Type` into `transaction_types (transaction_type_id [PK], type_name [UK])`.
2. Extract `Category` into `categories (category_id [PK], category_name [UK], transaction_type_id [FK])`, removing `Transaction_Type` from `transactions` so `Category -> Transaction_Type` lives cleanly inside `categories`.
3. Extract `Payment_Method` into `payment_methods (payment_method_id [PK], method_name [UK])`.
4. Extract `Account_Type` into `account_types (account_type_id [PK], account_name [UK])`.
5. Replace the text columns in `transactions` with foreign keys `category_id`, `payment_method_id`, and `account_type_id`.

### 5. After Normalization Tables (5 Relations in 3NF)

- **`transaction_types`** (`transaction_type_id` [PK], `type_name` [UK])
  - Example: `(1, 'Income')`, `(2, 'Expense')`
- **`categories`** (`category_id` [PK], `category_name` [UK], `transaction_type_id` [FK])
  - Example: `(1, 'Bills', 2)`, `(14, 'Salary', 1)`
- **`payment_methods`** (`payment_method_id` [PK], `method_name` [UK])
  - Example: `(1, 'Cash')`, `(5, 'UPI')`
- **`account_types`** (`account_type_id` [PK], `account_name` [UK])
  - Example: `(1, 'Credit Account')`, `(3, 'Savings')`
- **`transactions`** (`transaction_id` [PK], `transaction_date`, `category_id` [FK], `payment_method_id` [FK], `account_type_id` [FK], `description`, `amount`, `created_at`)
  - Example: `('TXN100001', '2025-09-21', 15, 5, 3, 'Clothing', 1336.51, ...)`

### 6. Reason for Decomposition
Every non-key attribute in all five tables depends **only** on its table's primary key (`the key, the whole key, and nothing but the key`). The transitive dependency `Transaction_ID -> Category -> Transaction_Type` has been eliminated, and master lookup entities can be inserted, updated, or queried independently without anomalies. All tables now satisfy **3NF**.

---

## Step 4: Boyce-Codd Normal Form (BCNF)

### 1. Before Normalization Tables
The five 3NF tables: `transaction_types`, `categories`, `payment_methods`, `account_types`, and `transactions`.

### 2. Identified Problem Check
A 3NF table violates BCNF **only if** there exists a non-trivial functional dependency $X \rightarrow Y$ where $X$ is **not** a superkey (for example, when overlapping composite candidate keys exist).

### 3. Determinants and Candidate Keys Verification

| Table | Candidate Keys | Non-Trivial FDs | Every LHS a Superkey? |
|---|---|---|---|
| `transaction_types` | `{transaction_type_id}`, `{type_name}` | `transaction_type_id -> type_name`<br>`type_name -> transaction_type_id` | **Yes** |
| `categories` | `{category_id}`, `{category_name}` | `category_id -> category_name, transaction_type_id`<br>`category_name -> category_id, transaction_type_id` | **Yes** |
| `payment_methods` | `{payment_method_id}`, `{method_name}` | `payment_method_id -> method_name`<br>`method_name -> payment_method_id` | **Yes** |
| `account_types` | `{account_type_id}`, `{account_name}` | `account_type_id -> account_name`<br>`account_name -> account_type_id` | **Yes** |
| `transactions` | `{transaction_id}` | `transaction_id -> all other columns` | **Yes** |

### 4. Decomposition Process
No BCNF violation exists in any of the five tables, so **no further decomposition is required**.

### 5. After Normalization Tables
The five tables from Step 3 remain unchanged as the final BCNF schema.

### 6. Reason Further Decomposition is Unnecessary
Every determinant in every table is a candidate key (protected by `PRIMARY KEY` or `UNIQUE` constraints). Splitting further would either break entity cohesion or create redundant tables without reducing redundancy. Therefore, the database schema is in **BCNF**.
