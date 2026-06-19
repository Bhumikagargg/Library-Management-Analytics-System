-- =====================================================================
-- 05_ANALYTICAL_QUERIES.SQL
-- Library Management & Analytics System
-- Purpose: Analytical SQL queries providing library insights and KPIs
-- Compatibility: MySQL 8.0+ / MySQL Workbench
-- =====================================================================

USE library_db;

-- =====================================================================
-- QUERY 1: Top 10 Most Borrowed Books
-- Purpose: Identifies high-demand titles to optimize purchasing and stock.
-- =====================================================================
SELECT 
    b.book_id,
    b.title AS book_title,
    a.name AS author_name,
    c.category_name,
    COUNT(l.loan_id) AS borrow_count
FROM loans l
INNER JOIN books b ON l.book_id = b.book_id
INNER JOIN authors a ON b.author_id = a.author_id
INNER JOIN categories c ON b.category_id = c.category_id
GROUP BY b.book_id, b.title, a.name, c.category_name
ORDER BY borrow_count DESC
LIMIT 10;


-- =====================================================================
-- QUERY 2: Members with the Most Books Borrowed
-- Purpose: Highlights power users for loyalty rewards or membership profiles.
-- =====================================================================
SELECT 
    m.member_id,
    m.name AS member_name,
    m.email AS member_email,
    COUNT(l.loan_id) AS total_borrowed
FROM loans l
INNER JOIN members m ON l.member_id = m.member_id
GROUP BY m.member_id, m.name, m.email
ORDER BY total_borrowed DESC
LIMIT 5;


-- =====================================================================
-- QUERY 3: Total Fines Collected, Grouped by Month
-- Purpose: Calculates financial revenue from paid fines on a monthly basis.
-- =====================================================================
SELECT 
    DATE_FORMAT(l.return_date, '%Y-%m') AS collection_month,
    COUNT(f.fine_id) AS fines_count,
    SUM(f.amount) AS total_amount_collected
FROM fines f
INNER JOIN loans l ON f.loan_id = l.loan_id
WHERE f.paid_status = 'Paid'
GROUP BY DATE_FORMAT(l.return_date, '%Y-%m')
ORDER BY collection_month DESC;


-- =====================================================================
-- QUERY 4: Books That Have Never Been Borrowed
-- Purpose: Identifies stagnant books (dead stock) that could be promoted 
--          or removed to save physical shelf space.
-- =====================================================================
-- Method 1: Using LEFT JOIN (Traditional approach)
SELECT 
    b.book_id,
    b.title AS book_title,
    a.name AS author_name,
    c.category_name,
    b.isbn
FROM books b
INNER JOIN authors a ON b.author_id = a.author_id
INNER JOIN categories c ON b.category_id = c.category_id
LEFT JOIN loans l ON b.book_id = l.book_id
WHERE l.loan_id IS NULL;


-- =====================================================================
-- QUERY 5: Average Loan Duration per Category
-- Purpose: Analyzes reading speed and interest time per genre to optimize 
--          standard loan periods (e.g. fantasy vs. history).
-- =====================================================================
SELECT 
    c.category_name,
    COUNT(l.loan_id) AS returned_loans_count,
    ROUND(AVG(DATEDIFF(l.return_date, l.loan_date)), 1) AS avg_days_borrowed
FROM loans l
INNER JOIN books b ON l.book_id = b.book_id
INNER JOIN categories c ON b.category_id = c.category_id
WHERE l.return_date IS NOT NULL
GROUP BY c.category_id, c.category_name
ORDER BY avg_days_borrowed DESC;


-- =====================================================================
-- QUERY 6: Rank Members by Number of Loans Using RANK()
-- Purpose: Assigns standard competition rankings to members based on activity.
--          Handles ties gracefully (e.g. duplicate positions).
-- =====================================================================
SELECT 
    m.member_id,
    m.name AS member_name,
    COUNT(l.loan_id) AS total_loans,
    RANK() OVER (ORDER BY COUNT(l.loan_id) DESC) AS member_rank
FROM members m
LEFT JOIN loans l ON m.member_id = l.member_id
GROUP BY m.member_id, m.name
ORDER BY member_rank ASC;


-- =====================================================================
-- QUERY 7: Running Total of Fines Collected Over Time (Window Function)
-- Purpose: Analyzes cumulative fine revenue over chronological time.
-- =====================================================================
SELECT 
    f.fine_id,
    l.loan_id,
    l.return_date AS payment_date,
    f.amount AS fine_amount,
    SUM(f.amount) OVER (ORDER BY l.return_date ASC, f.fine_id ASC) AS cumulative_revenue
FROM fines f
INNER JOIN loans l ON f.loan_id = l.loan_id
WHERE f.paid_status = 'Paid'
ORDER BY payment_date ASC;


-- =====================================================================
-- QUERY 8: Members with Overdue Books Currently (Active overdue loans)
-- Purpose: Generates target list for administrative follow-ups/notifications.
--          Identifies loans where return_date is NULL and due_date has passed.
-- =====================================================================
SELECT 
    m.member_id,
    m.name AS member_name,
    m.email AS member_email,
    m.phone AS member_phone,
    b.title AS book_title,
    l.due_date,
    DATEDIFF(CURRENT_DATE, l.due_date) AS days_overdue
FROM loans l
INNER JOIN members m ON l.member_id = m.member_id
INNER JOIN books b ON l.book_id = b.book_id
WHERE l.return_date IS NULL 
  AND l.due_date < CURRENT_DATE
ORDER BY days_overdue DESC;
