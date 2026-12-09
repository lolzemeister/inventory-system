-- view.sql
-- creates a product_catalogue view that cashiers can use without being able to see supplier details
-- insertions and deletions should immediately show up in the view

USE store;
DROP VIEW IF EXISTS product_catalogue;

CREATE VIEW product_catalogue AS
SELECT product_id, product_name, category_id, selling_price, stock_quantity, total_product_sales
FROM product;

SELECT *
FROM product_catalogue;
