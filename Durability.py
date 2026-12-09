"""Demonstrate MySQL point-in-time recovery with the inventory fixture on Windows."""

import argparse
import os
from pathlib import Path
import re
import secrets
from shutil import rmtree
import subprocess
import tempfile
import time


DEFAULT_MYSQL_BIN = Path(r"C:\Program Files\MySQL\MySQL Server 8.0\bin")
PROJECT = Path(__file__).resolve().parent
DATABASE = "inventory_durability"
CHECKOUTS = "CALL record_sale(36, 119, 14, 1);\nCALL record_sale(37, 120, 16, 1);"
SNAPSHOT = """
SELECT COUNT(*), COALESCE(SUM(total_amount), 0) FROM sale;
SELECT sale_id, total_amount FROM sale WHERE sale_id IN (36, 37) ORDER BY sale_id;
SELECT sale_item_id, sale_id, product_id, quantity, unit_price
FROM sale_item WHERE sale_id IN (36, 37) ORDER BY sale_item_id;
SELECT product_id, stock_quantity, total_product_sales
FROM product WHERE product_id IN (14, 16) ORDER BY product_id;
SELECT category_total_sales FROM category WHERE category_id = 4;
SELECT total_quantity_in_stock, total_inventory_sales, total_inventory_value,
       total_revenue, total_expenses
FROM inventory WHERE inventory_id = 1;
"""
STAGE_TOTALS = """
SELECT COUNT(*),
       (SELECT stock_quantity FROM product WHERE product_id = 14),
       (SELECT stock_quantity FROM product WHERE product_id = 16),
       (SELECT total_revenue FROM inventory WHERE inventory_id = 1)
FROM sale;
"""


def run(command, *, data=None, env=None, redact=()):
    result = subprocess.run(
        command, input=data, env=env, capture_output=True, timeout=45,
        creationflags=subprocess.CREATE_NO_WINDOW, check=False,
    )
    if result.returncode:
        details = result.stderr.decode("utf-8", errors="replace").strip()
        for secret in redact:
            details = details.replace(secret, "[redacted]")
        raise RuntimeError(f"{Path(command[0]).name} exited with {result.returncode}. {details}")
    return result.stdout.decode("utf-8").strip()


def log_errors(path):
    if path.is_file():
        return " ".join(line for line in path.read_text(errors="replace").splitlines()
                        if "[ERROR]" in line)
    return ""


def wait_for_server(server, log_path):
    deadline = time.monotonic() + 30
    while time.monotonic() < deadline and server.poll() is None:
        if log_path.is_file() and "ready for connections" in log_path.read_text(errors="replace"):
            return
        time.sleep(0.2)
    raise RuntimeError(f"The isolated MySQL server did not start. {log_errors(log_path)}")


def write_client_options(path, password):
    escaped = password.replace("\\", "\\\\").replace('"', '\\"')
    path.write_text(f'[client]\nuser=root\npassword="{escaped}"\n', encoding="utf-8")


def stop_server(server, command, env):
    if server is None or server.poll() is not None:
        return
    try:
        run(command, env=env)
        server.wait(timeout=8)
    except (RuntimeError, subprocess.TimeoutExpired):
        server.terminate()
        server.wait(timeout=8)


def demo(mysql_bin):
    server_binary, mysql, dump, binlog, admin = [
        str((mysql_bin / filename).resolve(strict=True))
        for filename in ("mysqld.exe", "mysql.exe", "mysqldump.exe", "mysqlbinlog.exe", "mysqladmin.exe")
    ]
    fixture = (PROJECT / "SampleData.sql").read_text(encoding="utf-8-sig")
    setup = "\n".join(
        [f"CREATE DATABASE {DATABASE} CHARACTER SET utf8mb4;", f"USE {DATABASE};"]
        + [(PROJECT / name).read_text(encoding="utf-8-sig")
           for name in ("Table.sql", "SampleData.sql", "Atomicity.sql")]
    )
    isolation = (PROJECT / "Isolation.sql").read_text(encoding="utf-8-sig")
    worksheet = (PROJECT / "LogRecovery.sql").read_text(encoding="utf-8-sig")
    reconciliation = re.search(r"/\*(.*?)\*/", fixture, re.DOTALL)
    if reconciliation is None:
        raise RuntimeError("SampleData.sql must contain the reconciliation queries.")

    output = Path(tempfile.mkdtemp(prefix="inventory-durability-")).resolve()
    instance = output / "instance"
    instance.mkdir()
    data_dir = instance / "data"
    init_log = instance / "initialize.log"
    server_log = instance / "server.log"
    client_config = instance / "client.ini"
    backup = output / "backup.sql"
    replay = output / "replay.sql"
    channel = f"InventoryDurability_{secrets.token_hex(8)}"
    env = dict(os.environ, MYSQL_TEST_LOGIN_FILE=str(instance / "unused-login.cnf"))
    connection = [f"--defaults-file={client_config}", "--protocol=MEMORY",
                  f"--shared-memory-base-name={channel}"]
    client = [mysql, *connection, "--connect-timeout=3", "--default-character-set=utf8mb4",
              "--batch", "--raw", "--skip-column-names"]

    def query(statement, database=None):
        command = client + ([f"--database={database}"] if database else [])
        data = statement.encode("utf-8") if isinstance(statement, str) else statement
        return run(command, data=data, env=env)

    def show_stage(label):
        count, stock_14, stock_16, revenue = query(STAGE_TOTALS, DATABASE).split("\t")
        print(f"{label} | {count} sales | stock 14={stock_14}, 16={stock_16} | revenue {revenue} CAD")

    server = None
    try:
        print("Starting an isolated MySQL instance.")
        paths = [f"--basedir={Path(server_binary).parent.parent}", f"--datadir={data_dir}"]
        try:
            run([server_binary, "--no-defaults", "--initialize", *paths, f"--log-error={init_log}"])
        except RuntimeError as error:
            raise RuntimeError(f"MySQL initialization failed. {log_errors(init_log)}") from error
        login = re.search(r"temporary password is generated for root@localhost:\s*(\S+)",
                          init_log.read_text(errors="replace"))
        if login is None:
            raise RuntimeError("MySQL did not generate a temporary login for the demo instance.")
        temporary_password = login[1]
        write_client_options(client_config, temporary_password)

        server = subprocess.Popen(
            [server_binary, "--no-defaults", *paths, f"--log-error={server_log}",
             f"--pid-file={instance / 'mysqld.pid'}", "--skip-networking", "--mysqlx=OFF",
             "--shared-memory", f"--shared-memory-base-name={channel}", "--server-id=1",
             "--log-bin=binlog", "--innodb-flush-log-at-trx-commit=1", "--sync-binlog=1"],
            creationflags=subprocess.CREATE_NO_WINDOW, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        wait_for_server(server, server_log)
        password = secrets.token_hex(24) + "Aa1!"
        change = f"ALTER USER 'root'@'localhost' IDENTIFIED BY '{password}';"
        run(client + ["--connect-expired-password"], data=change.encode(), env=env,
            redact=(password, temporary_password))
        write_client_options(client_config, password)

        version, actual_path, logging, skip_network, log_format = query(
            "SELECT VERSION(), @@datadir, @@log_bin, @@skip_networking, @@binlog_format;"
        ).split("\t")
        if Path(actual_path).resolve() != data_dir.resolve() or (logging, skip_network, log_format) != ("1", "1", "ROW"):
            raise RuntimeError("Expected the private data directory, row-based logging, and local-only access.")
        print(f"MySQL {version} is ready with binary logging enabled.")

        query(setup)
        baseline = query(SNAPSHOT, DATABASE)
        run([dump, *connection, "--single-transaction", "--source-data=2", "--routines",
             "--set-gtid-purged=OFF", "--no-tablespaces", f"--result-file={backup}", DATABASE], env=env)
        coordinates = re.search(r"(?:SOURCE|MASTER)_LOG_FILE='(binlog\.\d+)',\s*"
                                r"(?:SOURCE|MASTER)_LOG_POS=(\d+)", backup.read_text(encoding="utf-8"))
        if coordinates is None:
            raise RuntimeError("The backup did not contain binary-log coordinates.")
        log_name, start = coordinates.groups()
        print(f"Backup complete at {log_name} position {start}.")
        show_stage("At backup")

        query(isolation + "\n" + CHECKOUTS, DATABASE)
        committed = query(SNAPSHOT, DATABASE)
        if committed == baseline or query("SELECT COUNT(*) FROM sale WHERE sale_id IN (36, 37);", DATABASE) != "2":
            raise RuntimeError("Both post-backup sales must commit before recovery.")
        current_log, stop, *_ = query("SHOW MASTER STATUS;").split("\t")
        if current_log != log_name or int(stop) <= int(start):
            raise RuntimeError("Expected both sales in the same binary log after the backup position.")
        print(f"Sales 36 and 37 committed by position {stop}.")
        show_stage("After checkout")

        # The simulated loss is logged after the endpoint captured above.
        query(f"DROP DATABASE {DATABASE}; CREATE DATABASE {DATABASE} CHARACTER SET utf8mb4;")
        print("Removed and recreated the demo schema to simulate data loss.")
        run([binlog, "--no-defaults", "--skip-gtids", "--disable-log-bin",
             f"--start-position={start}", f"--stop-position={stop}",
             f"--result-file={replay}", str(data_dir / log_name)])
        query(backup.read_bytes(), DATABASE)
        if query(SNAPSHOT, DATABASE) != baseline:
            raise RuntimeError("The restored backup did not match the pre-sale state.")
        show_stage("Backup only")

        query(replay.read_bytes(), DATABASE)
        if query(SNAPSHOT, DATABASE) != committed:
            raise RuntimeError("The replayed state did not match the committed sales and inventory.")
        if query(reconciliation[1], DATABASE):
            raise RuntimeError("The recovered database did not pass the fixture reconciliation checks.")
        show_stage("After replay")
        print("Recovered both sales, their line items, stock, and summaries. Reconciliation passed.")

        worksheet_rows = [line.split("\t") for line in query(worksheet, DATABASE).splitlines()]
        if worksheet_rows != [
            ["Disk at crash", "1", "2"],
            ["Redo T1", "0", "2"],
            ["Undo T2 latest write", "0", "3"],
            ["Undo T2 earliest write", "0", "1"],
        ]:
            raise RuntimeError("The worksheet recovery did not preserve T1 and undo both T2 writes.")
        print("Worksheet undo/redo:")
        for stage, stock_14, stock_16 in worksheet_rows:
            print(f"{stage} | stock 14={stock_14}, 16={stock_16}")

        print(f"Backup file  {backup}")
        print(f"Replay file  {replay}")
    finally:
        stop_server(server, [admin, *connection, "--connect-timeout=3", "shutdown"], env)
        resolved_instance = instance.resolve(strict=True)
        if resolved_instance.parent != output or resolved_instance.name != "instance":
            raise RuntimeError("The isolated instance directory resolved outside the demo run.")
        rmtree(resolved_instance)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mysql-bin", type=Path, default=DEFAULT_MYSQL_BIN,
                        help="Path to the MySQL 8.0 bin directory")
    demo(parser.parse_args().mysql_bin)
