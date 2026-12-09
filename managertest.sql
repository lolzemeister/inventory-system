-- show permissions for manager

SELECT * FROM store.sale
LIMIT 10;

SELECT * FROM store.inventory;


-- revenue report

SELECT p.product_name, SUM(si.quantity * si.unit_price) AS revenue
FROM store.product p
JOIN store.sale_item si ON si.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY revenue DESC;

-- insert test product
INSERT INTO store.product (product_id, product_name, supplier_id, category_id, selling_price, stock_quantity, total_product_sales)
VALUES (100, 'test', 1, 1, 9.99, 5, 0);

-- delete test product
DELETE FROM store.product WHERE product_id = 100;