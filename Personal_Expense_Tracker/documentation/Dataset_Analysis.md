# Part 1: Dataset Quality Analysis & Cleaning Report

**Source Dataset:** `dataset/original_dataset.csv` (exact copy of `personal_expense_tracker_messy_5000.csv`)  
**Cleaned Dataset:** `dataset/cleaned_dataset.csv`

---

## 1. Dataset Overview & Attribute Inventory

- **Total Raw Records:** `5,000` data rows (`5,001` lines including header)
- **Original Columns (8):**

| # | Original Column | Observed Raw Values / Format | Target SQL Data Type | Nullability |
|---|---|---|---|---|
| 1 | `Transaction_ID` | String codes (`TXN100001` – `TXN105000`) | `VARCHAR(20)` | `NOT NULL` (Unique/PK) |
| 2 | `Date` | Mixed date strings (2025 calendar year) & invalid text | `DATE` | `NOT NULL` |
| 3 | `Transaction_Type` | `Income`, `Expense` (with case/space noise) | Lookup FK (`INT`) -> `VARCHAR(20)` | `NOT NULL` |
| 4 | `Category` | 16 distinct categories (with case/space/typo noise) | Lookup FK (`INT`) -> `VARCHAR(50)` | `NOT NULL` |
| 5 | `Description` | Free/short text describing transaction (optional) | `VARCHAR(150)` | `NULL` allowed |
| 6 | `Amount` | Positive decimals (up to 2 decimal places), currency strings, invalid strings, zero/negatives | `DECIMAL(12, 2)` | `NOT NULL` (`> 0`) |
| 7 | `Payment_Method` | 6 payment methods (with case/space noise) | Lookup FK (`INT`) -> `VARCHAR(30)` | `NOT NULL` |
| 8 | `Account_Type` | 4 account types (with case/space noise) | Lookup FK (`INT`) -> `VARCHAR(30)` | `NOT NULL` |

---

## 2. Detailed Data Quality Audit (All 5,000 Raw Rows)

### 2.1 Duplicate `Transaction_ID` Analysis
- **Duplicate `Transaction_ID` Groups:** `35`
- **Extra Duplicate Rows:** `35`
- **Exact Duplicates vs. Conflicting Records:**
  - All `35` duplicate `Transaction_ID` pairs are **100% exact duplicates** across all 8 columns (`0` conflicting records).
  - None of the 35 duplicate rows contain missing or invalid fields.
  - **Example Duplicate IDs:** `TXN100471`, `TXN100549`, `TXN100752`, `TXN100852`, `TXN100876`, `TXN100996`, `TXN101345`, `TXN101837`, `TXN102134`, `TXN102337`, etc.
- **Cleaning Decision:** Retain the first occurrence of each duplicate `Transaction_ID` and remove the `35` exact duplicate copies. Because they are exact duplicates, no unique transaction information is lost. After deduplication, **`4,965` unique `Transaction_ID` records** remain.

---

### 2.2 Missing / Blank (`NULL`) Values

| Column | Missing in All 5,000 Rows | Missing in 4,965 Unique-ID Rows | Handling Decision |
|---|---:|---:|---|
| `Transaction_ID` | 0 | 0 | Required Primary Key |
| `Date` | 35 | 35 | Quarantined (cannot invent transaction date) |
| `Transaction_Type` | 20 | 20 | Quarantined (do not fabricate missing core attribute) |
| `Category` | 35 | 35 | Quarantined (do not fabricate missing core attribute) |
| `Description` | 182 | 180 (`167` in clean rows) | **Retained as SQL `NULL`** (optional field) |
| `Amount` | 22 | 22 | Quarantined (cannot invent monetary amount) |
| `Payment_Method` | 44 | 44 | Quarantined (do not fabricate payment channel) |
| `Account_Type` | 35 | 35 | Quarantined (do not fabricate account type) |

---

### 2.3 Case Inconsistency & Unnecessary Whitespace

Leading/trailing spaces and inconsistent capitalization inflated the number of distinct string values in four categorical columns:

| Column | Rows with Leading/Trailing Spaces | Raw Distinct Values (incl. blank) | Clean Canonical Values |
|---|---:|---:|---|
| `Transaction_Type` | 277 | 11 (e.g., `EXPENSE`, `expense `, `income `) | **2** (`Expense`, `Income`) |
| `Category` | 277 | 94 (e.g., `gift`, ` Travel `, `GROCERIES `) | **16** (10 Expense + 6 Income) |
| `Payment_Method` | 263 | 30 (e.g., `upi`, ` Credit Card `, `NET BANKING`) | **6** (`Cash`, `Credit Card`, `Debit Card`, `Net Banking`, `UPI`, `Wallet`) |
| `Account_Type` | 253 | 21 (e.g., ` savings `, `SAVINGS`, `credit account`) | **4** (`Credit Account`, `Current`, `Savings`, `Wallet`) |

---

### 2.4 Category Spelling Errors Found & Corrected (36 Rows)

| Raw Spelling Variant (case-insensitive) | Occurrence Count | Canonical Category |
|---|---:|---|
| `Health Care` | 7 | `Healthcare` |
| `Entertainmnt` | 6 | `Entertainment` |
| `Healthcar` | 6 | `Healthcare` |
| `Educaton` | 6 | `Education` |
| `Travelling` | 4 | `Travel` |
| `grocry` | 4 | `Groceries` |
| `Grocery` | 2 | `Groceries` |
| `Shoping` | 1 | `Shopping` |

---

### 2.5 Date Format & Invalid Date Issues

Out of `5,000` rows, `4,597` had standard `YYYY-MM-DD` dates, `35` were blank, and **`368` rows** had non-standard or invalid date strings:

| Pattern / Value | Count | Action Taken |
|---|---:|---|
| `YYYY/MM/DD` (e.g., `2025/04/14`) | 73 | Parsed & converted to `YYYY-MM-DD` |
| `DD/MM/YYYY` (valid slash dates, e.g., `15/03/2025`) | 98 | Parsed (`dd/MM/yyyy`) & converted to `YYYY-MM-DD` |
| `MM-DD-YYYY` (valid dash dates, e.g., `05-17-2025`) | 98 | Parsed (`MM-dd-yyyy`) & converted to `YYYY-MM-DD` |
| `DD-MMM-YYYY` (e.g., `06-Mar-2025`) | 81 | Parsed & converted to `YYYY-MM-DD` |
| `unknown-date` | 7 | **Quarantined** (unparseable) |
| `32/13/2025` | 6 | **Quarantined** (impossible day/month) |
| `not-a-date` | 5 | **Quarantined** (unparseable) |

> **Note on `DD/MM/YYYY` vs `MM-DD-YYYY`:** Verification across all slash (`xx/yy/2025`) dates showed `65` with `xx > 12` and `0` valid dates with `yy > 12` (the only 6 `yy > 12` slash entries were `32/13/2025`), confirming slash dates use `DD/MM/YYYY`. Conversely, dash-separated (`xx-yy-2025`) dates had `0` with `xx > 12` and `63` with `yy > 12`, confirming dash dates use `MM-DD-YYYY`.

---

### 2.6 Invalid or Inconsistent `Amount` Values

| Anomaly Type | Raw Examples | Count | Action Taken |
|---|---|---:|---|
| Currency symbol & comma formatting | `"₹1,200"` | 6 | Stripped `₹` and `,` -> converted to `1200.00` (**retained**) |
| Blank / Missing | `""` | 22 | **Quarantined** |
| Non-numeric text | `N/A` (5), `five hundred` (5), `unknown` (4) | 14 | **Quarantined** (note: `"five hundred"` is ambiguous/non-numeric per strict numeric parsing) |
| Zero / Negative values | `0` (4), `-150` (6), `-999.5` (8) | 18 | **Quarantined** (`CHECK (amount > 0)` rule for transactions) |

- **Valid Amount Range (Cleaned Dataset):** Minimum `₹76.36`, Maximum `₹246,994.56` (up to 2 decimal places). High-value outliers (`> ₹25,000`) are genuine high-value records and are **retained** in the database.

---

## 3. Cleaning Rules & Complete Record Reconciliation

### Cleaning Pipeline Applied
1. **Preserve Original Data:** Original file saved untouched at `dataset/original_dataset.csv`.
2. **Exact Deduplication:** Removed `35` exact duplicate rows, keeping the first occurrence of each `Transaction_ID`.
3. **Text Normalization:** Trimmed leading/trailing whitespace on all fields; standardized casing (`Income`, `Expense`, `Title Case` for categories/accounts/payment methods, `UPI` uppercase).
4. **Spelling Correction:** Mapped the 8 known category typos to their canonical category names.
5. **Date & Monetary Standardization:** Parsed all valid date formats into ISO `YYYY-MM-DD` and stripped `₹` / `,` from `"₹1,200"` into decimal `1200.00`.
6. **NULL Handling:** Kept `167` missing `Description` values as `NULL` (empty in CSV, `NULL` in MySQL) without inventing placeholder text.
7. **Quarantine Instead of Silent Deletion:** The `235` unique-ID rows failing one or more required attributes (`Date`, `Transaction_Type`, `Category`, `Amount > 0`, `Payment_Method`, `Account_Type`)—including `6` rows with two defects each—are stored in `quarantined_transactions` in MySQL with explicit `rejection_reason` values.

### Reconciliation Summary

| Reconciliation Metric | Record Count |
|---|---:|
| **Original CSV Row Count** | **5,000** |
| Exact Duplicate Rows Removed | 35 |
| Unique `Transaction_ID` Records Evaluated | 4,965 |
| Clean Valid Records (`dataset/cleaned_dataset.csv` -> `transactions` table) | **4,730** |
| Defective Records Preserved (`quarantined_transactions` table) | **235** |
| **Total Accounted Records (`35 + 4,730 + 235`)** | **5,000** |

### Cleaned Dataset Financial Summary (`4,730` Valid Records)
- **Date Range:** `2025-01-01` to `2025-12-31`
- **Income Records:** `848` | **Total Income:** `₹8,491,606.53`
- **Expense Records:** `3,882` | **Total Expenses:** `₹10,824,393.15`
- **Net Balance:** `-₹2,332,786.62`
