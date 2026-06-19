-- =====================================================================
-- 01_SCHEMA.SQL
-- Library Management & Analytics System
-- Purpose: Create database and normalized tables (3NF) with constraints
-- Compatibility: MySQL 8.0+ / MySQL Workbench
-- =====================================================================

-- 1. DATABASE CREATION
-- Drop the database if it already exists to allow for a clean reinstall
DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db;
USE library_db;

-- =====================================================================
-- 2. TABLE CREATION & RELATIONSHIPS
-- =====================================================================

-- Table: authors
-- Stores details about book authors
CREATE TABLE authors (
    author_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    country VARCHAR(100) DEFAULT 'Unknown',
    CONSTRAINT chk_author_name CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Table: categories
-- Stores book genres/categories
CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT chk_category_name CHECK (CHAR_LENGTH(TRIM(category_name)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Table: books
-- Stores library books with reference to authors and categories.
-- Maintains total and current available copy counts.
CREATE TABLE books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    author_id INT NOT NULL,
    category_id INT NOT NULL,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    total_copies INT NOT NULL DEFAULT 1,
    available_copies INT NOT NULL DEFAULT 1,
    
    -- Relationships
    FOREIGN KEY (author_id) REFERENCES authors(author_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
        
    -- Integrity Constraints
    CONSTRAINT chk_title CHECK (CHAR_LENGTH(TRIM(title)) > 0),
    CONSTRAINT chk_total_copies CHECK (total_copies >= 0),
    CONSTRAINT chk_available_copies CHECK (available_copies >= 0),
    CONSTRAINT chk_copies_integrity CHECK (available_copies <= total_copies)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Table: members
-- Stores library membership profiles and contact information
CREATE TABLE members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(20),
    join_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    
    -- Integrity Constraints
    CONSTRAINT chk_member_name CHECK (CHAR_LENGTH(TRIM(name)) > 0),
    CONSTRAINT chk_email_format CHECK (email LIKE '%_@__%.__%')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Table: loans
-- Tracks books borrowed by members, including dates and return statuses
CREATE TABLE loans (
    loan_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    member_id INT NOT NULL,
    loan_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE NOT NULL,
    return_date DATE DEFAULT NULL,
    
    -- Relationships
    FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
        
    -- Integrity Constraints
    CONSTRAINT chk_dates CHECK (due_date >= loan_date),
    CONSTRAINT chk_return_date CHECK (return_date IS NULL OR return_date >= loan_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Table: fines
-- Records fines issued to members for overdue book returns
CREATE TABLE fines (
    fine_id INT AUTO_INCREMENT PRIMARY KEY,
    loan_id INT NOT NULL UNIQUE, -- 1-to-1 relationship with loans (one fine record per overdue loan)
    amount DECIMAL(8, 2) NOT NULL,
    paid_status VARCHAR(20) NOT NULL DEFAULT 'Unpaid',
    
    -- Relationships
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
        
    -- Integrity Constraints
    CONSTRAINT chk_fine_amount CHECK (amount >= 0.00),
    CONSTRAINT chk_paid_status CHECK (paid_status IN ('Paid', 'Unpaid', 'Waived'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
