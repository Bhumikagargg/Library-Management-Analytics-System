-- =====================================================================
-- 04_VIEWS.SQL
-- Library Management & Analytics System
-- Purpose: Implement standard database views for reports and dashboards
-- Compatibility: MySQL 8.0+ / MySQL Workbench
-- =====================================================================

USE library_db;

-- =====================================================================
-- 1. VIEW: overdue_books_view
-- Purpose: Identifies all books currently outstanding beyond their due date,
--          linked to the borrowing member's contact details and days overdue.
-- =====================================================================
CREATE OR REPLACE VIEW overdue_books_view AS
SELECT 
    l.loan_id,
    m.member_id,
    m.name AS member_name,
    m.email AS member_email,
    m.phone AS member_phone,
    b.book_id,
    b.title AS book_title,
    b.isbn AS book_isbn,
    l.loan_date,
    l.due_date,
    DATEDIFF(CURRENT_DATE, l.due_date) AS days_overdue,
    -- Establishes estimated fine accrued based on current date
    ROUND(DATEDIFF(CURRENT_DATE, l.due_date) * 0.50, 2) AS estimated_fine_accrued
FROM loans l
INNER JOIN members m ON l.member_id = m.member_id
INNER JOIN books b ON l.book_id = b.book_id
WHERE l.return_date IS NULL 
  AND l.due_date < CURRENT_DATE
ORDER BY days_overdue DESC;


-- =====================================================================
-- 2. VIEW: monthly_borrowing_summary
-- Purpose: Aggregates historical lending volume categorized by month and year.
-- =====================================================================
CREATE OR REPLACE VIEW monthly_borrowing_summary AS
SELECT 
    DATE_FORMAT(loan_date, '%Y-%m') AS month_year,
    YEAR(loan_date) AS loan_year,
    MONTHNAME(loan_date) AS loan_month_name,
    COUNT(*) AS total_loans_issued
FROM loans
GROUP BY DATE_FORMAT(loan_date, '%Y-%m'), YEAR(loan_date), MONTHNAME(loan_date)
ORDER BY month_year DESC;
