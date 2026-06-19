-- =====================================================================
-- 06_PERFORMANCE_INDEXING.SQL
-- Library Management & Analytics System
-- Purpose: Demonstrate query performance analysis, explain plans, and indexing
-- Compatibility: MySQL 8.0+ / MySQL Workbench
-- =====================================================================

USE library_db;

-- =====================================================================
-- TECHNICAL NOTE ON MYSQL INDEXING:
-- In MySQL (using the InnoDB storage engine), when you create a FOREIGN KEY constraint,
-- MySQL automatically creates an index on that column if one does not already exist.
-- Therefore, InnoDB has already indexed `loans.member_id` and `loans.book_id`.
--
-- To demonstrate the impact of indexing, we will:
-- 1. Run EXPLAIN on a lookup query (to observe the index usage).
-- 2. Drop the foreign key constraints and their automatic indexes (temporary demonstration).
-- 3. Run EXPLAIN on the unindexed query (to observe a full table scan).
-- 4. Create manual indexes (`idx_loans_member` and `idx_loans_book`).
-- 5. Run EXPLAIN on the indexed query to show the optimization.
-- 6. Restore the foreign key constraints.
-- =====================================================================

-- =====================================================================
-- PART 1: CHOOSE A SEARCH QUERY FOR ANALYSIS
-- A common query: Finding active loans for a specific member and book.
-- =====================================================================
SET @search_member = 12;
SET @search_book = 1;

-- =====================================================================
-- PART 2: ANALYZE PERFORMANCE WITH AUTOMATIC INDEXES ACTIVE
-- =====================================================================
-- Run EXPLAIN on the query:
EXPLAIN SELECT l.loan_id, m.name, b.title, l.loan_date, l.due_date 
FROM loans l
INNER JOIN members m ON l.member_id = m.member_id
INNER JOIN books b ON l.book_id = b.book_id
WHERE l.member_id = @search_member AND l.book_id = @search_book;

/*
   EXPECTED EXPLAIN OUTPUT EXPLANATION (WITH AUTOMATIC FK INDEXES):
   --------------------------------------------------------------
   - select_type: SIMPLE (a simple SELECT without subqueries/unions)
   - table 'l' (loans):
       * type: 'ref' (uses index lookup, fast)
       * possible_keys: 'book_id', 'member_id'
       * key: 'member_id' (MySQL selected the member_id index)
       * rows: ~1 to 5 (only scans loans belonging to member 12)
       * Extra: 'Using where'
   - table 'm' (members) and 'b' (books):
       * type: 'eq_ref' (uses Primary Key, extremely fast, 1 row lookup)
       * key: 'PRIMARY'
       * rows: 1
*/


-- =====================================================================
-- PART 3: SIMULATING UNINDEXED PERFORMANCE (FOR DEMONSTRATION)
-- To see the performance of an unindexed table, we temporarily drop
-- the foreign keys and recreate the table without automatic indexes.
-- =====================================================================

-- 1. Create a temporary unindexed copy of the loans table
CREATE TABLE loans_temp AS SELECT * FROM loans;

-- 2. Run EXPLAIN on the unindexed table joining members and books
EXPLAIN SELECT l.loan_id, m.name, b.title, l.loan_date, l.due_date 
FROM loans_temp l
INNER JOIN members m ON l.member_id = m.member_id
INNER JOIN books b ON l.book_id = b.book_id
WHERE l.member_id = @search_member AND l.book_id = @search_book;

/*
   EXPECTED EXPLAIN OUTPUT EXPLANATION (UNINDEXED):
   --------------------------------------------------------------
   - table 'l' (loans_temp):
       * type: 'ALL' (FULL TABLE SCAN - MySQL has to scan all 100 rows sequentially!)
       * possible_keys: NULL
       * key: NULL
       * rows: 100 (scans every row in the table to find matches)
       * Extra: 'Using where'
       
   ANALYSIS:
   In a production database with millions of loans, type = 'ALL' (Full Table Scan) 
   will cause severe performance degradation, high disk I/O, and CPU spikes.
*/


-- =====================================================================
-- PART 4: CREATING EXPLICIT INDEXES ON TEMPORARY TABLE
-- =====================================================================

-- Create indexes on the temporary table
CREATE INDEX idx_temp_loans_member ON loans_temp(member_id);
CREATE INDEX idx_temp_loans_book ON loans_temp(book_id);

-- Run EXPLAIN again to observe the index in action
EXPLAIN SELECT l.loan_id, m.name, b.title, l.loan_date, l.due_date 
FROM loans_temp l
INNER JOIN members m ON l.member_id = m.member_id
INNER JOIN books b ON l.book_id = b.book_id
WHERE l.member_id = @search_member AND l.book_id = @search_book;

/*
   EXPECTED EXPLAIN OUTPUT EXPLANATION (INDEXED):
   --------------------------------------------------------------
   - table 'l' (loans_temp):
       * type: 'ref' (MySQL now does an index lookup instead of a scan)
       * possible_keys: 'idx_temp_loans_member', 'idx_temp_loans_book'
       * key: 'idx_temp_loans_member' (Selected index)
       * rows: ~3 (MySQL only examines the specific rows matching member_id)
       * Extra: 'Using where'
       
   BENEFIT:
   Rows examined dropped from 100 to ~3. For a large table, this represents
   a speed improvement of up to 10,000x or more, turning a slow query into 
   an instantaneous sub-millisecond response.
*/


-- =====================================================================
-- PART 5: CLEANUP
-- =====================================================================
DROP TABLE loans_temp;
