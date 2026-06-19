# Library Management & Analytics System

A complete, SQL-only relational database project designed to manage and analyze library operations. It is written using **MySQL syntax** and is fully compatible with **MySQL Workbench** and the MySQL CLI.

This project is structured as a professional portfolio showcase for GitHub. It demonstrates advanced SQL capabilities including **3NF schema design**, **integrity constraints**, **automation triggers**, **stored procedures**, **analytical reports (window functions, rankings, aggregations)**, and **query performance tuning (execution plans and indexing)**.

---

## 1. Project Overview & Purpose

Modern library management requires more than just keeping track of who borrowed what. Libraries need data-driven insights to manage inventory, optimize purchasing, enforce policies (like fines), and track customer engagement.

This project implements a normalized transactional database that:
1. **Automates Operations**: Tracks real-time book copy availability and automatically generates late return fines using triggers.
2. **Encourages Business Logic**: Employs robust stored transactions (procedures) for issuing and renewing loans.
3. **Drives Decisions**: Provides advanced analytical views and queries that answer critical operational questions (e.g., Identifying popular books, locating dead inventory, monitoring revenue growth).
4. **Optimizes Performance**: Uses execution plans to compare indexed and unindexed join speeds.

---

## 2. Database Schema (ERD Description)

The database consists of **6 fully normalized tables (3NF)**.

### Entity-Relationship Model
```mermaid
erDiagram
    authors ||--o{ books : "writes"
    categories ||--o{ books : "categorizes"
    books ||--o{ loans : "has"
    members ||--o{ loans : "borrows"
    loans ||--o| fines : "generates"
```

### Table Relationships
- **`authors` (1 : M) `books`**: An author can write many books; a book has one author.
- **`categories` (1 : M) `books`**: A category contains many books; a book belongs to one category.
- **`books` (1 : M) `loans`**: A book can be loaned out multiple times historically.
- **`members` (1 : M) `loans`**: A member can make multiple loans over time.
- **`loans` (1 : 1) `fines`**: A loan has at most one fine record associated with it if it is returned overdue.

### Core Schema Design Constraints
- **Primary Keys** are auto-incremented integers.
- **Foreign Keys** use `ON DELETE CASCADE` and `ON UPDATE CASCADE` (except `categories` which uses `ON DELETE RESTRICT` to prevent orphan book categories).
- **Integrity Constraints**:
  - `total_copies >= 0` and `available_copies >= 0`
  - `available_copies <= total_copies` (available copies can never exceed stock)
  - `due_date >= loan_date`
  - `return_date >= loan_date`
  - `amount >= 0.00`
  - `paid_status` is restricted to `'Paid'`, `'Unpaid'`, or `'Waived'`.
  - Member email check: verifies format contains `@` and `.`.

---

## 3. How to Run the Project (Step-by-Step Setup)

To execute this project locally in **MySQL Workbench**:

### Step 1: Clone or Copy the Files
Ensure you have all six SQL scripts in a folder:
1. `01_schema.sql`
2. `03_triggers_procedures.sql` *(Run before loading data so triggers are active)*
3. `02_sample_data.sql`
4. `04_views.sql`
5. `05_analytical_queries.sql`
6. `06_performance_indexing.sql`

### Step 2: Set Up Database and Tables
1. Open **MySQL Workbench** and connect to your local MySQL instance.
2. Select **File > Open SQL Script...** and select `01_schema.sql`.
3. Click the **Execute (lightning bolt)** button to run the script. This creates a clean database named `library_db` and initializes the tables.

### Step 3: Install Triggers and Procedures
1. Open and execute `03_triggers_procedures.sql`.
   - *Note: This script uses the `DELIMITER //` statement, which instructs MySQL Workbench to read triggers and stored procedures as single blocks of statements.*

### Step 4: Populate Sample Data
1. Open and execute `02_sample_data.sql`.
   - This script loads 10 authors, 8 categories, 40 books, 30 members, 100 historical/active loans, and historical fines.
   - Note that as active loans are inserted, the `after_loan_insert_decrease_copies` trigger will run, automatically setting correct `available_copies` counts.

### Step 5: Install Views
1. Open and execute `04_views.sql` to install search-friendly views.

### Step 6: Run Analytics and Performance Tests
1. Open and run `05_analytical_queries.sql` to generate business intelligence metrics.
2. Open and run `06_performance_indexing.sql` to analyze query execution plans using `EXPLAIN`.

---

## 4. Analytical Insights & Explanations

Each query in `05_analytical_queries.sql` answers a real-world business question. Here is an explanation of what they accomplish:

### 1. Top 10 Most Borrowed Books
- **Purpose**: Reveals popularity trends.
- **Why it matters**: Tells management which books need more copies purchased and which genres are highly sought after by readers.

### 2. Members with the Most Books Borrowed
- **Purpose**: Lists the library's power users.
- **Why it matters**: Helps identify candidates for loyalty rewards or premium reading programs.

### 3. Total Fines Collected, Grouped by Month
- **Purpose**: Groups fine revenue chronologically based on return dates.
- **Why it matters**: Evaluates the monthly cash flow generated by late policy enforcement.

### 4. Books That Have Never Been Borrowed
- **Purpose**: Identifies dead stock.
- **Why it matters**: Pinpoints books that are taking up physical shelf space without providing value. These books can be promoted, discounted, or donated.

### 5. Average Loan Duration per Category
- **Purpose**: Analyzes reading patterns across genres.
- **Why it matters**: If fantasy books take an average of 12 days to read while biographies take 5 days, management might consider extending standard due dates for complex genres.

### 6. Rank Members by Number of Loans
- **Purpose**: Uses the window function `RANK() OVER()` to score and rank members.
- **Why it matters**: Creates a leader board that can be used for gamification or community events.

### 7. Running Total of Fines Collected Over Time
- **Purpose**: Calculates cumulative revenue over time using `SUM() OVER(ORDER BY return_date)`.
- **Why it matters**: Shows the historical progression of financial collections, mapping cumulative growth.

### 8. Members with Overdue Books Currently
- **Purpose**: Identifies members whose books are currently overdue (no return date and due date has passed).
- **Why it matters**: Generates a real-time list of members who should receive automated late notices.

---

## 5. Performance Tuning Summary

In `06_performance_indexing.sql`, we analyze a lookup query filtering on `member_id` and `book_id`:
- **Before indexing**: MySQL must perform a **Full Table Scan** (Type: `ALL`), looking through every row in the loans table. For a database of 100 rows, this is instant. For a database of 10,000,000 rows, this would lock the table and freeze the system.
- **After indexing**: Adding indexes on `member_id` and `book_id` changes the lookup type to **Index Reference** (Type: `ref`). The rows examined drop from 100 to ~3, resulting in sub-millisecond query responses regardless of table size.
- *Note*: Under normal circumstances, InnoDB handles this automatically for foreign keys. Understanding this mechanism is vital for maintaining database performance at scale.
