-- final_assignment.sql
-- DROP/CREATE DB
DROP DATABASE IF EXISTS pharmacy_db;
CREATE DATABASE pharmacy_db CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE pharmacy_db;

-- ========== CORE TABLES ==========
-- categories
CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

-- suppliers
CREATE TABLE suppliers (
  supplier_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  contact_person VARCHAR(100),
  phone VARCHAR(20),
  email VARCHAR(100),
  address TEXT
) ENGINE=InnoDB;

-- products
CREATE TABLE products (
  product_id INT AUTO_INCREMENT PRIMARY KEY,
  sku VARCHAR(50) NOT NULL UNIQUE,
  product_name VARCHAR(200) NOT NULL,
  category_id INT NOT NULL,
  supplier_id INT,
  unit_price DECIMAL(10,2) NOT NULL,
  reorder_level INT NOT NULL DEFAULT 10,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- inventory (one row per product)
CREATE TABLE inventory (
  product_id INT PRIMARY KEY,
  quantity INT NOT NULL DEFAULT 0,
  last_updated DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- customers
CREATE TABLE customers (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100),
  phone VARCHAR(20),
  email VARCHAR(100) UNIQUE,
  address TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- employees
CREATE TABLE employees (
  employee_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100),
  role VARCHAR(50),
  email VARCHAR(100) UNIQUE,
  hired_date DATE,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- sales (order header)
CREATE TABLE sales (
  sale_id INT AUTO_INCREMENT PRIMARY KEY,
  order_date DATETIME DEFAULT CURRENT_TIMESTAMP,
  customer_id INT,
  total_amount DECIMAL(12,2) NOT NULL,
  status ENUM('PENDING','PAID','CANCELLED') DEFAULT 'PENDING',
  created_by INT,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE SET NULL,
  FOREIGN KEY (created_by) REFERENCES employees(employee_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- sale_items (order lines)
CREATE TABLE sale_items (
  sale_item_id INT AUTO_INCREMENT PRIMARY KEY,
  sale_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  line_total DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
  FOREIGN KEY (sale_id) REFERENCES sales(sale_id) ON DELETE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
) ENGINE=InnoDB;

-- purchases (stock replenishment header)
CREATE TABLE purchases (
  purchase_id INT AUTO_INCREMENT PRIMARY KEY,
  supplier_id INT,
  purchase_date DATETIME DEFAULT CURRENT_TIMESTAMP,
  total_amount DECIMAL(12,2),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- purchase_items
CREATE TABLE purchase_items (
  purchase_item_id INT AUTO_INCREMENT PRIMARY KEY,
  purchase_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_cost DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (purchase_id) REFERENCES purchases(purchase_id) ON DELETE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
) ENGINE=InnoDB;

-- payments (sales payments)
CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  sale_id INT NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
  method ENUM('CASH','M-PESA','CARD') DEFAULT 'CASH',
  FOREIGN KEY (sale_id) REFERENCES sales(sale_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ========== INDEXES (optional additional) ==========
CREATE INDEX idx_products_name ON products(product_name);
CREATE INDEX idx_inventory_quantity ON inventory(quantity);

-- ========== SAMPLE DATA ==========
DELIMITER //

CREATE TRIGGER trg_before_insert_sale_item
BEFORE INSERT ON sale_items
FOR EACH ROW
BEGIN
  DECLARE current_qty INT;
  SELECT quantity INTO current_qty FROM inventory WHERE product_id = NEW.product_id FOR UPDATE;
  IF current_qty IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product not found in inventory';
  END IF;
  IF current_qty < NEW.quantity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock for product';
  END IF;
  UPDATE inventory SET quantity = quantity - NEW.quantity WHERE product_id = NEW.product_id;
END;
//

DELIMITER ;

--SEED DATA

-- =========================
-- Seed Categories
-- =========================
INSERT INTO categories (name, description) VALUES
('OTC', 'Over the counter medicines'),
('Prescription', 'Doctor prescribed medicines'),
('Supplements', 'Vitamins and food supplements'),
('Baby Care', 'Medicines and supplies for infants'),
('Personal Care', 'Soaps, lotions, and personal care products');

-- =========================
-- Seed Suppliers
-- =========================
INSERT INTO suppliers (name, contact_person, phone, email, address) VALUES
('MediSupplies Kenya', 'James Mwangi', '0712345678', 'james.mwangi1@gmail.com', 'Nairobi'),
('HealthPlus Distributors', 'Grace Atieno', '0723456789', 'grace.atieno2@gmail.com', 'Kisumu'),
('PharmaSource Ltd', 'Ali Hussein', '0734567890', 'ali.hussein3@gmail.com', 'Mombasa'),
('WellCare Wholesale', 'Mary Wanjiku', '0745678901', 'mary.wanjiku4@gmail.com', 'Nakuru'),
('Kenya Health Hub', 'Peter Kiptoo', '0756789012', 'peter.kiptoo5@gmail.com', 'Eldoret'),
('BioPharma Kenya', 'Faith Achieng', '0767890123', 'faith.achieng6@gmail.com', 'Kakamega'),
('CityMeds Suppliers', 'Samuel Kariuki', '0778901234', 'samuel.kariuki7@gmail.com', 'Nyeri'),
('CarePharm Distributors', 'Janet Chebet', '0789012345', 'janet.chebet8@gmail.com', 'Kericho'),
('VitalMeds Ltd', 'Brian Mutiso', '0790123456', 'brian.mutiso9@gmail.com', 'Machakos'),
('PharmWorld Kenya', 'Emily Njeri', '0701234567', 'emily.njeri0@gmail.com', 'Meru');

-- =========================
-- Seed Products (few examples, continue to ~50)
-- =========================
INSERT INTO products (sku, product_name, category_id, supplier_id, unit_price, reorder_level) VALUES
('SKU001','Paracetamol 500mg', 1, 1, 50.00, 20),
('SKU002','Amoxicillin 250mg', 2, 2, 120.00, 15),
('SKU003','Vitamin C Tablets 100mg', 3, 3, 200.00, 10),
('SKU004','Cough Syrup 100ml', 1, 4, 180.00, 12),
('SKU005','Baby Diapers Small Pack', 4, 5, 350.00, 8),
('SKU006','Hand Sanitizer 500ml', 5, 6, 300.00, 10);

-- =========================
-- Seed Inventory
-- =========================
INSERT INTO inventory (product_id, quantity) VALUES
(1, 150), (2, 80), (3, 60), (4, 100), (5, 40), (6, 70);

-- =========================
-- Seed Customers (showing 5, expand to ~100)
-- =========================
INSERT INTO customers (first_name, last_name, phone, email, address) VALUES
('John','Otieno','0712345678','john.otieno1@gmail.com','Nairobi'),
('Amina','Hassan','0723456789','amina.hassan2@gmail.com','Mombasa'),
('Brian','Kiprotich','0734567890','brian.kiprotich3@gmail.com','Eldoret'),
('Faith','Wanjiku','0745678901','faith.wanjiku4@gmail.com','Nakuru'),
('Daniel','Mwangi','0756789012','daniel.mwangi5@gmail.com','Kisumu');
-- (Generate ~95 more)

-- =========================
-- Seed Employees
-- =========================
INSERT INTO employees (first_name, last_name, role, email, hired_date) VALUES
('Jane','Njeri','Pharmacist','jane.njeri1@gmail.com','2021-03-15'),
('Michael','Ochieng','Cashier','michael.ochieng2@gmail.com','2022-07-10'),
('Sarah','Wambui','Technician','sarah.wambui3@gmail.com','2023-01-20'),
('Paul','Koech','Manager','paul.koech4@gmail.com','2020-11-05'),
('Cynthia','Akinyi','Pharmacist','cynthia.akinyi5@gmail.com','2021-08-12');

-- =========================
-- Seed Sales (link to customer_id & employee_id)
-- =========================
INSERT INTO sales (order_date, customer_id, total_amount, status, created_by) VALUES
('2025-09-01 10:30:00', 1, 230.00, 'PAID', 1),
('2025-09-02 14:15:00', 2, 150.00, 'PAID', 2);

-- =========================
-- Seed Sale Items
-- =========================
INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
(1, 1, 2, 50.00),
(1, 3, 1, 200.00),
(2, 2, 1, 120.00);

-- =========================
-- Seed Payments
-- =========================
INSERT INTO payments (sale_id, amount, payment_date, method) VALUES
(1, 230.00, '2025-09-01 10:35:00', 'CASH'),
(2, 150.00, '2025-09-02 14:20:00', 'M-PESA');



-- 1. INNER JOIN: list sale lines with product details
SELECT s.sale_id, s.order_date, si.quantity, si.unit_price, p.product_name
FROM sale_items si
INNER JOIN sales s ON si.sale_id = s.sale_id
INNER JOIN products p ON si.product_id = p.product_id;

-- 2. LEFT JOIN: list all products and any matching inventory
SELECT p.product_id, p.product_name, i.quantity
FROM products p
LEFT JOIN inventory i ON p.product_id = i.product_id;

-- 3. RIGHT JOIN: list purchases and supplier info (example)
SELECT pu.purchase_date, su.name AS supplier_name, pi.quantity, pr.product_name
FROM suppliers su
RIGHT JOIN purchases pu ON su.supplier_id = pu.supplier_id
LEFT JOIN purchase_items pi ON pu.purchase_id = pi.purchase_id
LEFT JOIN products pr ON pi.product_id = pr.product_id
LIMIT 10;

-- Low stock report
SELECT p.product_id, p.product_name, i.quantity, p.reorder_level
FROM products p
JOIN inventory i ON p.product_id = i.product_id
WHERE i.quantity <= p.reorder_level;

