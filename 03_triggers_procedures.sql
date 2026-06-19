-- =====================================================================
-- 03_TRIGGERS_PROCEDURES.SQL
-- Library Management & Analytics System
-- Purpose: Implement automation triggers and stored business procedures
-- Compatibility: MySQL 8.0+ / MySQL Workbench
-- =====================================================================

USE library_db;

-- =====================================================================
-- 1. TRIGGERS FOR COPY MANAGEMENT
-- =====================================================================

-- Trigger: after_loan_insert_decrease_copies
-- Purpose: Automatically decrements the available copy count of a book
--          when a new active loan is created.
DELIMITER //

CREATE TRIGGER after_loan_insert_decrease_copies
AFTER INSERT ON loans
FOR EACH ROW
BEGIN
    -- Only decrease available copies if the loan is active (return_date is NULL)
    IF NEW.return_date IS NULL THEN
        UPDATE books
        SET available_copies = available_copies - 1
        WHERE book_id = NEW.book_id;
    END IF;
END //

DELIMITER ;


-- Trigger: after_loan_update_increase_copies
-- Purpose: Automatically increments the available copy count of a book
--          when a book is returned (return_date changes from NULL to DATE).
DELIMITER //

CREATE TRIGGER after_loan_update_increase_copies
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
    -- If the book is being returned (return_date transitions from NULL to a value)
    IF OLD.return_date IS NULL AND NEW.return_date IS NOT NULL THEN
        UPDATE books
        SET available_copies = available_copies + 1
        WHERE book_id = NEW.book_id;
    END IF;
END //

DELIMITER ;


-- =====================================================================
-- 2. TRIGGER FOR AUTOMATIC FINE GENERATION
-- =====================================================================

-- Trigger: after_loan_return_insert_fine
-- Purpose: Automatically calculates and inserts a fine record when a book 
--          is returned past its due date. Rate: $0.50 per day late.
DELIMITER //

CREATE TRIGGER after_loan_return_insert_fine
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
    -- Check if the book was returned and if the return date is past the due date
    IF OLD.return_date IS NULL AND NEW.return_date IS NOT NULL AND NEW.return_date > NEW.due_date THEN
        -- Insert a new fine record (DATEDIFF calculates the number of overdue days)
        INSERT INTO fines (loan_id, amount, paid_status)
        VALUES (
            NEW.loan_id, 
            DATEDIFF(NEW.return_date, NEW.due_date) * 0.50, 
            'Unpaid'
        );
    END IF;
END //

DELIMITER ;


-- =====================================================================
-- 3. STORED PROCEDURES
-- =====================================================================

-- Procedure: IssueBook
-- Purpose: Safely issues a book to a member. Checks if the member and book
--          exist, and verifies that available copies exist before creating the loan.
DELIMITER //

CREATE PROCEDURE IssueBook(
    IN p_member_id INT,
    IN p_book_id INT
)
BEGIN
    DECLARE v_available INT;
    DECLARE v_book_exists INT;
    DECLARE v_member_exists INT;

    -- Start a transaction to ensure atomic operations
    START TRANSACTION;

    -- Check if member exists
    SELECT COUNT(*) INTO v_member_exists FROM members WHERE member_id = p_member_id;
    IF v_member_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Member does not exist.';
    END IF;

    -- Check if book exists
    SELECT COUNT(*) INTO v_book_exists FROM books WHERE book_id = p_book_id;
    IF v_book_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Book does not exist.';
    END IF;

    -- Retrieve current availability
    SELECT available_copies INTO v_available FROM books WHERE book_id = p_book_id;

    -- Check copy availability
    IF v_available > 0 THEN
        -- Insert new loan. This will fire after_loan_insert_decrease_copies trigger
        INSERT INTO loans (book_id, member_id, loan_date, due_date, return_date)
        VALUES (
            p_book_id, 
            p_member_id, 
            CURRENT_DATE, 
            DATE_ADD(CURRENT_DATE, INTERVAL 14 DAY), 
            NULL
        );
        COMMIT;
    ELSE
        -- Raise exception if no copies are available
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: No copies of this book are currently available.';
    END IF;
END //

DELIMITER ;


-- Procedure: RenewLoan
-- Purpose: Extends the due date of an active loan by 14 days. 
--          Prevents renewal if the book has already been returned.
DELIMITER //

CREATE PROCEDURE RenewLoan(
    IN p_loan_id INT
)
BEGIN
    DECLARE v_return_date DATE;
    DECLARE v_loan_exists INT;

    -- Check if loan exists
    SELECT COUNT(*) INTO v_loan_exists FROM loans WHERE loan_id = p_loan_id;
    IF v_loan_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Loan record not found.';
    END IF;

    -- Check return status
    SELECT return_date INTO v_return_date FROM loans WHERE loan_id = p_loan_id;

    IF v_return_date IS NULL THEN
        -- Extend due date by 14 days from its current due date
        UPDATE loans
        SET due_date = DATE_ADD(due_date, INTERVAL 14 DAY)
        WHERE loan_id = p_loan_id;
    ELSE
        -- Raise exception if the book was already returned
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Cannot renew a book that has already been returned.';
    END IF;
END //

DELIMITER ;
