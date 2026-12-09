-- roles.sql
-- create users to add into roles
-- define roles: cashier, stock clerk, manager and grant access
-- cashiers can record sales
-- stock clerks can record deliveries
-- managers can manage products, access financial reports

DROP USER IF EXISTS 'cashier1'@'localhost';
CREATE USER 'cashier1'@'localhost' IDENTIFIED BY 'password1';
DROP USER IF EXISTS 'cashier2'@'localhost';
CREATE USER 'cashier2'@'localhost' IDENTIFIED BY 'password2';
DROP USER IF EXISTS 'stockclerk1'@'localhost';
CREATE USER 'stockclerk1'@'localhost' IDENTIFIED BY 'password3';
DROP USER IF EXISTS 'stockclerk2'@'localhost';
CREATE USER 'stockclerk2'@'localhost' IDENTIFIED BY 'password4';
DROP USER IF EXISTS 'manager'@'localhost';
CREATE USER 'manager'@'localhost' IDENTIFIED BY 'password5';


USE store;

CREATE ROLE IF NOT EXISTS cashier;
GRANT INSERT ON store.sale TO cashier;
GRANT INSERT ON store.sale_item TO cashier;
GRANT SELECT ON store.product_catalogue TO cashier;

CREATE ROLE IF NOT EXISTS stock_clerk;
GRANT INSERT ON store.stock_receipt TO stock_clerk;
GRANT INSERT ON store.stock_receipt_item TO stock_clerk;
GRANT INSERT, UPDATE ON store.inventory TO stock_clerk;

CREATE ROLE IF NOT EXISTS manager;
GRANT SELECT ON store.* TO manager;
GRANT INSERT, UPDATE, DELETE ON store.product TO manager;
GRANT INSERT, UPDATE, DELETE ON store.supplier TO manager;
GRANT INSERT, UPDATE, DELETE ON store.category TO manager;
GRANT UPDATE ON store.inventory TO manager;


GRANT cashier TO 'cashier1'@'localhost';
SET DEFAULT ROLE cashier TO 'cashier1'@'localhost';
GRANT cashier TO 'cashier2'@'localhost';
SET DEFAULT ROLE cashier TO 'cashier2'@'localhost';
GRANT stock_clerk TO 'stockclerk1'@'localhost';
SET DEFAULT ROLE stock_clerk TO 'stockclerk1'@'localhost';
GRANT stock_clerk TO 'stockclerk2'@'localhost';
SET DEFAULT ROLE stock_clerk TO 'stockclerk2'@'localhost';
GRANT manager TO 'manager'@'localhost';
SET DEFAULT ROLE manager TO 'manager'@'localhost';

-- REVOKE INSERT ON store.sale TO cashier;


