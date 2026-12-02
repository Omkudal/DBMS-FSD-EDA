# Functional Dependencies Analysis

This document derives all functional dependencies (FDs) directly from `dataset/original_dataset.csv` (`personal_expense_tracker_messy_5000.csv`) and `dataset/cleaned_dataset.csv`, along with explicit business rules.

---

## 1. Original Relation & Attributes

Let the cleaned base relation before decomposition be `R`:

$$R(\text{Transaction\_ID}, \text{Date}, \text{Transaction\_Type}, \text{Category}, \text{Description}, \text{Amount}, \text{Payment\_Method}, \text{Account\_Type})$$

---

## 2. Functional Dependencies Observed in the Dataset

### FD1: Primary Key Dependency
$$\text{Transaction\_ID} \rightarrow \text{Date}, \text{Transaction\_Type}, \text{Category}, \text{Description}, \text{Amount}, \text{Payment\_Method}, \text{Account\_Type}$$

- **Evidence from Dataset:** After removing the `35` exact duplicate rows, every `Transaction_ID` (`TXN100001` – `TXN105000`) is globally unique across all `4,965` unique records (`0` conflicting IDs). Therefore, knowing `Transaction_ID` uniquely determines all other 7 attributes.
- **Candidate Key of `R`:** $\{\text{Transaction\_ID}\}$ (single-column key).

### FD2: Category Determines Transaction Type (Transitive Dependency)
$$\text{Category} \rightarrow \text{Transaction\_Type}$$

- **Evidence from Dataset:** Across all `4,945` non-null `(Category, Transaction_Type)` pairs in the raw dataset (and all `4,730` rows in `cleaned_dataset.csv`), every single category maps exclusively to **one** transaction type with **zero** overlap:

| Transaction Type | Categories (16 Total) |
|---|---|
| **Expense** (10) | `Bills`, `Education`, `Entertainment`, `Food`, `Fuel`, `Groceries`, `Healthcare`, `Rent`, `Shopping`, `Travel` |
| **Income** (6) | `Business`, `Freelance`, `Gift`, `Interest`, `Salary`, `Scholarship` |

- **Why this matters:** Because $\text{Transaction\_ID} \rightarrow \text{Category}$ and $\text{Category} \rightarrow \text{Transaction\_Type}$ (while $\text{Category} \not\rightarrow \text{Transaction\_ID}$), `Transaction_Type` is **transitively dependent** on `Transaction_ID` via `Category`.

---

## 3. Attribute Relationships Examined & Business Rules Assumed

### What about `Description -> Category`?
- **Empirical Observation:** In the synthetic dataset, the `45` distinct description phrases (e.g., `Auto fare`, `Electricity bill`, `Monthly salary`) each happen to appear under a single category because the synthetic generator picked descriptions from category-specific templates. Also, `167` valid transactions have `NULL` descriptions.
- **Business Rule Assumed:** In real-world personal finance, `Description` is an **optional free-text user memo** (`NULL` allowed), not a master classification entity. Two different transactions can share a generic description (e.g., `"Online payment"` or `"Gift"`) while belonging to different categories, and missing descriptions (`NULL`) cannot determine a category.
- **Decision:** Do **not** declare `Description -> Category` as a structural functional dependency; keep `description` as a nullable attribute inside `transactions`.

### Lookup Surrogate Keys (Database Design Rule)
To enforce referential integrity, eliminate repeated text values (`Savings`, `Credit Card`, `UPI`, etc.), and support future renames cleanly, surrogate integer primary keys are introduced for the four categorical domains:

1. **Transaction Types (`transaction_types`)**:
   - `transaction_type_id -> type_name`
   - `type_name -> transaction_type_id` (enforced via `UNIQUE`)
2. **Categories (`categories`)**:
   - `category_id -> category_name, transaction_type_id`
   - `category_name -> category_id, transaction_type_id` (enforced via `UNIQUE`)
3. **Payment Methods (`payment_methods`)**:
   - `payment_method_id -> method_name`
   - `method_name -> payment_method_id` (enforced via `UNIQUE`)
4. **Account Types (`account_types`)**:
   - `account_type_id -> account_name`
   - `account_name -> account_type_id` (enforced via `UNIQUE`)
5. **Transactions (`transactions`)**:
   - `transaction_id -> transaction_date, category_id, payment_method_id, account_type_id, description, amount, created_at`

---

## 4. Dependency Summary Matrix

| Table | Determinant (LHS) | Dependent Attributes (RHS) | LHS is Superkey? |
|---|---|---|---|
| `transaction_types` | `transaction_type_id` | `type_name` | Yes (PK) |
| `transaction_types` | `type_name` | `transaction_type_id` | Yes (`UNIQUE`) |
| `categories` | `category_id` | `category_name, transaction_type_id` | Yes (PK) |
| `categories` | `category_name` | `category_id, transaction_type_id` | Yes (`UNIQUE`) |
| `payment_methods` | `payment_method_id` | `method_name` | Yes (PK) |
| `payment_methods` | `method_name` | `payment_method_id` | Yes (`UNIQUE`) |
| `account_types` | `account_type_id` | `account_name` | Yes (PK) |
| `account_types` | `account_name` | `account_type_id` | Yes (`UNIQUE`) |
| `transactions` | `transaction_id` | `transaction_date, category_id, payment_method_id, account_type_id, description, amount, created_at` | Yes (PK) |
