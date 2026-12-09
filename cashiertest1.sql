-- test permissions 
-- select from catalogue should work
-- creating sales should work

USE store; 

SELECT * FROM store.product_catalogue;

INSERT INTO store.sale (sale_id, sale_date, total_amount) VALUES (130, '2026-11-14 09:00:00', 4.98);
INSERT INTO store.sale_item (sale_item_id, sale_id, product_id, quantity, unit_price)
VALUES (180, 130, 3, 2, 2.49);

