-- CSC 370 worksheet-style undo/redo recovery using two inventory stock values.
-- Run with a database selected. The temporary table represents the state on disk.
--
-- Undo/redo log, in order. Each update records the value before and after it.
-- <CKPT>
-- <START T1>
-- <T1, stock_14, 1, 0>
-- <START T2>
-- <T2, stock_16, 1, 3>
-- <COMMIT T1>
-- <T2, stock_16, 3, 2>
-- Crash: T1's change has yet to reach disk and both T2 changes have reached it.

CREATE TEMPORARY TABLE recovery_disk (
    stock_14 INT NOT NULL,
    stock_16 INT NOT NULL
) ENGINE=InnoDB;

INSERT INTO recovery_disk (stock_14, stock_16) VALUES (1, 2);
SELECT 'Disk at crash' AS stage, stock_14, stock_16 FROM recovery_disk;

-- Scan forward from the checkpoint and use T1's new value because it committed.
UPDATE recovery_disk SET stock_14 = 0;
SELECT 'Redo T1' AS stage, stock_14, stock_16 FROM recovery_disk;

-- Scan backward and use the old values from unfinished T2.
UPDATE recovery_disk SET stock_16 = 3;
SELECT 'Undo T2 latest write' AS stage, stock_14, stock_16 FROM recovery_disk;

UPDATE recovery_disk SET stock_16 = 1;
SELECT 'Undo T2 earliest write' AS stage, stock_14, stock_16 FROM recovery_disk;

DROP TEMPORARY TABLE recovery_disk;
