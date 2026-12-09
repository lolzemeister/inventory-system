-- trigger_demo.sql
-- file to test/demonstrate the triggers in triggers.sql

USE store;

-- check starting quantity (should be 516)
UPDATE inventory
SET total_quantity_in_stock = (SELECT SUM(stock_quantity) FROM product)
WHERE inventory_id = 1;


-- demo 1: sale reduces stock 
-- sell one Classic Potato Chips 200g (product_id = 1)

SELECT product_id, product_name, stock_quantity FROM product 
WHERE product_id = 1;
SELECT total_quantity_in_stock FROM inventory 
WHERE inventory_id = 1;

INSERT INTO sale (sale_id, sale_date, total_amount) VALUES (120, '2026-10-12 11:30:00', 3.49);
INSERT INTO sale_item (sale_item_id, sale_id, product_id, quantity, unit_price)
VALUES (100, 120, 1, 1, 3.49);

-- check quantity in stock (should be 60)(61 - 1)
SELECT product_id, product_name, stock_quantity 
FROM product
WHERE product_id = 1;
-- check inventory stock (should be 515)
SELECT total_quantity_in_stock
FROM inventory
WHERE inventory_id = 1;


-- demo 2: stock received increases stock
-- receive 10 Ice Cream Sandwiches in stock (product_id = 12)

SELECT product_id, product_name, stock_quantity FROM product
WHERE product_id = 12;
SELECT total_quantity_in_stock FROM inventory
WHERE inventory_id = 1;

INSERT INTO stock_receipt (stock_receipt_id, receipt_date, supplier_id, total_cost)
VALUES (15, '2020-09-29 08:00:00', 3, 29.90);
INSERT INTO stock_receipt_item (stock_receipt_item_id, stock_receipt_id, product_id, quantity, unit_cost)
VALUES (40, 15, 12, 10, 2.99);

-- check quantity in stock (should be 11)(1 + 10)
SELECT product_id, product_name, stock_quantity
FROM product
WHERE product_id = 12;

-- check inventory stock (should be 525)
SELECT total_quantity_in_stock
FROM inventory
WHERE inventory_id = 1;




