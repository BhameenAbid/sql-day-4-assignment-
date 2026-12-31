/*=============================================================
  DAY 4 HOMEWORK - DDL, DML, DATA TYPES AND CONSTRAINTS
  Database: BikeStores Sample Database (SQL Server)
  Solutions for Q1-Q30

  Note: Run this script on a practice copy of BikeStores first.
  Some questions change or delete data, so read each section
  before running it. Run the script once unless you reset data.
=============================================================*/

USE BikeStores;
GO

/*=============================================================
  SECTION A: DATA TYPES & CONSTRAINTS
=============================================================*/

-- Q1: DECIMAL(5,2) or DECIMAL(6,3) can store a weight such as 2.500 kg.
-- DECIMAL(6,3) allows three digits after the decimal point.

-- Q2: zip_code is VARCHAR because some postal codes can start with 0
-- and postal codes are identifiers, not numbers used in calculations.

-- Q3: TINYINT is a good choice because order_status only needs values
-- from 1 to 4. It uses less storage than INT.

-- Q4: The INSERT or UPDATE will fail because 0 is outside the allowed
-- range. The CHECK constraint only accepts ratings from 1 to 5.

-- Q5: Email is usually expected to be unique for each staff member.
-- Phone numbers may be shared or missing, so a UNIQUE constraint may
-- not be suitable for every business.

/*=============================================================
  SECTION B: DDL (CREATE, ALTER, DROP)
=============================================================*/

-- Q6: Create loyalty_programs.
IF OBJECT_ID('sales.loyalty_programs', 'U') IS NULL
BEGIN
    CREATE TABLE sales.loyalty_programs
    (
        program_id INT IDENTITY(1,1) PRIMARY KEY,
        program_name VARCHAR(100) NOT NULL UNIQUE,
        discount_rate DECIMAL(3,2) NOT NULL
            CONSTRAINT DF_loyalty_programs_discount DEFAULT (0.05),
        start_date DATE NOT NULL
            CONSTRAINT DF_loyalty_programs_start DEFAULT (CONVERT(DATE, GETDATE())),
        end_date DATE NULL,
        CONSTRAINT CK_loyalty_programs_discount
            CHECK (discount_rate BETWEEN 0.00 AND 0.50)
    );
END;
GO

-- Q7: Add loyalty_program_id to customers if it is not already there.
IF COL_LENGTH('sales.customers', 'loyalty_program_id') IS NULL
BEGIN
    ALTER TABLE sales.customers
    ADD loyalty_program_id INT NULL;
END;
GO

-- Q8: Connect customers to loyalty_programs with a foreign key.
IF NOT EXISTS
(
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'FK_customers_loyalty_programs'
      AND parent_object_id = OBJECT_ID('sales.customers')
)
BEGIN
    ALTER TABLE sales.customers
    ADD CONSTRAINT FK_customers_loyalty_programs
        FOREIGN KEY (loyalty_program_id)
        REFERENCES sales.loyalty_programs(program_id);
END;
GO

-- Q9: Change zip_code from VARCHAR(5) to VARCHAR(10).
ALTER TABLE sales.customers
ALTER COLUMN zip_code VARCHAR(10) NULL;
GO

-- Q10: Add birth_date if it does not exist, then drop it.
IF COL_LENGTH('sales.customers', 'birth_date') IS NULL
BEGIN
    ALTER TABLE sales.customers ADD birth_date DATE NULL;
END;

IF COL_LENGTH('sales.customers', 'birth_date') IS NOT NULL
BEGIN
    ALTER TABLE sales.customers DROP COLUMN birth_date;
END;
GO

-- Q11: Create product_reviews with primary key, foreign keys and rating check.
IF OBJECT_ID('production.product_reviews', 'U') IS NULL
BEGIN
    CREATE TABLE production.product_reviews
    (
        review_id INT IDENTITY(1,1) PRIMARY KEY,
        product_id INT NOT NULL,
        customer_id INT NOT NULL,
        rating TINYINT NOT NULL,
        review_text VARCHAR(1000) NULL,
        review_date DATE NOT NULL
            CONSTRAINT DF_product_reviews_date DEFAULT (CONVERT(DATE, GETDATE())),
        CONSTRAINT CK_product_reviews_rating CHECK (rating BETWEEN 1 AND 5),
        CONSTRAINT FK_product_reviews_products
            FOREIGN KEY (product_id) REFERENCES production.products(product_id),
        CONSTRAINT FK_product_reviews_customers
            FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id)
    );
END;
GO

/*=============================================================
  SECTION C: INSERT STATEMENTS
=============================================================*/

-- Q12: Insert Santa Cruz into production.brands.
IF NOT EXISTS (SELECT 1 FROM production.brands WHERE brand_name = 'Santa Cruz')
BEGIN
    INSERT INTO production.brands (brand_name)
    VALUES ('Santa Cruz');
END;
GO

-- Q13: Insert the three categories if they are not already present.
INSERT INTO production.categories (category_name)
SELECT v.category_name
FROM (VALUES ('Mountain'), ('Road'), ('Hybrid')) AS v(category_name)
WHERE NOT EXISTS
(
    SELECT 1
    FROM production.categories c
    WHERE c.category_name = v.category_name
);
GO

-- Q14: Insert Santa Cruz Bronson using the IDs found by name.
IF NOT EXISTS
(
    SELECT 1 FROM production.products
    WHERE product_name = 'Santa Cruz Bronson'
)
BEGIN
    INSERT INTO production.products
        (product_name, brand_id, category_id, model_year, list_price)
    SELECT
        'Santa Cruz Bronson', b.brand_id, c.category_id, 2025, 4299.99
    FROM production.brands b
    CROSS JOIN production.categories c
    WHERE b.brand_name = 'Santa Cruz'
      AND c.category_name = 'Mountain';
END;
GO

-- Q15: Create a backup table with the same columns, then copy CA customers.
IF OBJECT_ID('sales.ca_customers_backup', 'U') IS NULL
BEGIN
    SELECT TOP (0) *
    INTO sales.ca_customers_backup
    FROM sales.customers;
END;

INSERT INTO sales.ca_customers_backup
SELECT c.*
FROM sales.customers c
WHERE c.state = 'CA'
  AND NOT EXISTS
  (
      SELECT 1
      FROM sales.ca_customers_backup b
      WHERE b.customer_id = c.customer_id
  );
GO

/*=============================================================
  SECTION D: UPDATE STATEMENTS
=============================================================*/

-- Q16: Update the phone number for customer 10.
UPDATE sales.customers
SET phone = '(555) 123-4567'
WHERE customer_id = 10;
GO

-- Q17: Increase the price of Road category products by 8%.
UPDATE p
SET p.list_price = p.list_price * 1.08
FROM production.products p
INNER JOIN production.categories c
    ON p.category_id = c.category_id
WHERE c.category_name = 'Road';
GO

-- Q18: Set shipped_date to three days after order_date for completed orders.
UPDATE sales.orders
SET shipped_date = DATEADD(DAY, 3, order_date)
WHERE order_status = 4
  AND shipped_date IS NULL;
GO

-- Q19: Set the manager for staff working at store 1 to staff member 5.
UPDATE sales.staffs
SET manager_id = 5
WHERE store_id = 1;
GO

-- Q20: Update the discount for the requested order item.
UPDATE sales.order_items
SET discount = 0.15
WHERE order_id = 100
  AND item_id = 2;
GO

/*=============================================================
  SECTION E: DELETE STATEMENTS
  Important: These statements permanently delete matching rows.
=============================================================*/

-- Q21: Remove the product inserted in Q14 first because it references
-- the Santa Cruz brand. Then delete the brand inserted in Q12.
DELETE FROM production.products
WHERE product_name = 'Santa Cruz Bronson'
  AND brand_id IN
  (
      SELECT brand_id
      FROM production.brands
      WHERE brand_name = 'Santa Cruz'
  );

DELETE FROM production.brands
WHERE brand_name = 'Santa Cruz';
GO

-- Q22: Delete order items where quantity is zero.
DELETE FROM sales.order_items
WHERE quantity = 0;
GO

-- Q23: Delete customers who have never placed an order.
-- This can affect customer records, so use it only on practice data.
DELETE FROM sales.customers
WHERE NOT EXISTS
(
    SELECT 1
    FROM sales.orders o
    WHERE o.customer_id = sales.customers.customer_id
);
GO

-- Q24: Delete products with price above 10000 and model year before 2020.
DELETE FROM production.products
WHERE list_price > 10000
  AND model_year < 2020;
GO

-- Q25: Drop the foreign key from Q8 before dropping its referenced table.
IF EXISTS
(
    SELECT 1 FROM sys.foreign_keys
    WHERE name = 'FK_customers_loyalty_programs'
      AND parent_object_id = OBJECT_ID('sales.customers')
)
BEGIN
    ALTER TABLE sales.customers
    DROP CONSTRAINT FK_customers_loyalty_programs;
END;

IF OBJECT_ID('sales.loyalty_programs', 'U') IS NOT NULL
BEGIN
    DROP TABLE sales.loyalty_programs;
END;
GO

/*=============================================================
  SECTION F: COMBINED & CHALLENGE QUESTIONS
=============================================================*/

-- Q26: Create a store, add three staff members and add stock.
-- The whole operation is rolled back if any step fails.
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @NewStoreID INT;

    INSERT INTO sales.stores
        (store_name, phone, email, street, city, state, zip_code)
    VALUES
        ('Downtown LA', '(555) 200-1000', 'downtownla@example.com',
         '100 Main Street', 'Los Angeles', 'CA', '90001');

    SET @NewStoreID = SCOPE_IDENTITY();

    INSERT INTO sales.staffs
        (first_name, last_name, email, phone, active, store_id, manager_id)
    VALUES
        ('Alex', 'Taylor', 'alex.taylor@example.com', '(555) 200-1001', 1, @NewStoreID, NULL),
        ('Jamie', 'Morgan', 'jamie.morgan@example.com', '(555) 200-1002', 1, @NewStoreID, NULL),
        ('Chris', 'Lee', 'chris.lee@example.com', '(555) 200-1003', 1, @NewStoreID, NULL);

    INSERT INTO production.stocks (store_id, product_id, quantity)
    VALUES (@NewStoreID, 1, 100);

    COMMIT TRANSACTION;
    PRINT 'Store, staff and stock were added successfully.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT 'The operation failed. All changes were rolled back.';
    THROW;
END CATCH;
GO

-- Q27: Add tax_amount and calculate 8% tax for existing order items.
IF COL_LENGTH('sales.order_items', 'tax_amount') IS NULL
BEGIN
    ALTER TABLE sales.order_items
    ADD tax_amount DECIMAL(8,2) NOT NULL
        CONSTRAINT DF_order_items_tax_amount DEFAULT (0.00);
END;

UPDATE sales.order_items
SET tax_amount = ROUND(list_price * quantity * discount * 0.08, 2);
GO

-- Q28: Remove duplicate customer email addresses, keeping the smallest ID.
-- Rows with NULL email are not treated as duplicates.
;WITH DuplicateEmails AS
(
    SELECT
        customer_id,
        ROW_NUMBER() OVER
        (
            PARTITION BY email
            ORDER BY customer_id
        ) AS row_num
    FROM sales.customers
    WHERE email IS NOT NULL
)
DELETE FROM DuplicateEmails
WHERE row_num > 1;
GO

-- Q29: Archive orders from 2020 or earlier, then delete them from orders.
-- The transaction keeps the archive and delete steps together.
BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID('sales.orders_archive', 'U') IS NULL
    BEGIN
        SELECT TOP (0) *
        INTO sales.orders_archive
        FROM sales.orders;
    END;

    INSERT INTO sales.orders_archive
    SELECT o.*
    FROM sales.orders o
    WHERE o.order_date < '2021-01-01'
      AND NOT EXISTS
      (
          SELECT 1
          FROM sales.orders_archive a
          WHERE a.order_id = o.order_id
      );

    -- Delete dependent order items first because they reference orders.
    DELETE oi
    FROM sales.order_items oi
    INNER JOIN sales.orders o
        ON oi.order_id = o.order_id
    WHERE o.order_date < '2021-01-01';

    DELETE FROM sales.orders
    WHERE order_date < '2021-01-01';

    COMMIT TRANSACTION;
    PRINT 'Older orders were archived and removed from the active orders table.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- Q30: Add a CHECK constraint for list_price and model_year.
IF NOT EXISTS
(
    SELECT 1 FROM sys.check_constraints
    WHERE name = 'CK_products_price_model_year'
      AND parent_object_id = OBJECT_ID('production.products')
)
BEGIN
    ALTER TABLE production.products
    ADD CONSTRAINT CK_products_price_model_year
    CHECK
    (
        list_price >= 0
        AND model_year BETWEEN 1900 AND YEAR(GETDATE()) + 1
    );
END;
GO

/*=============================================================
  END OF DAY 4 HOMEWORK
=============================================================*/
