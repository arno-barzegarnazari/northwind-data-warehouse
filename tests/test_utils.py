"""
tests/test_utils.py
-------------------
Unit tests for utils.py using pytest + unittest.mock.
No live SQL Server connection required.
"""

import pytest
from unittest.mock import mock_open, patch, MagicMock
import sys, os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import utils


# ===========================================================================
# generate_execution_id
# ===========================================================================

class TestGenerateExecutionId:
    def test_returns_string(self):
        eid = utils.generate_execution_id()
        assert isinstance(eid, str)

    def test_is_uuid_format(self):
        import uuid
        eid = utils.generate_execution_id()
        # Should not raise
        uuid.UUID(eid)

    def test_unique_each_call(self):
        assert utils.generate_execution_id() != utils.generate_execution_id()


# ===========================================================================
# read_sql_script
# ===========================================================================

class TestReadSqlScript:
    def test_success_returns_content(self, tmp_path):
        sql_file = tmp_path / "test.sql"
        sql_file.write_text("SELECT 1;", encoding="utf-8")
        result = utils.read_sql_script(str(sql_file))
        assert result == "SELECT 1;"

    def test_file_not_found_raises(self):
        with pytest.raises(FileNotFoundError):
            utils.read_sql_script("/nonexistent/path/query.sql")

    def test_empty_file_returns_empty_string(self, tmp_path):
        sql_file = tmp_path / "empty.sql"
        sql_file.write_text("", encoding="utf-8")
        result = utils.read_sql_script(str(sql_file))
        assert result == ""


# ===========================================================================
# parse_db_config
# ===========================================================================

CFG_CONTENT = """
[sql_server]
server = my_server
database = ORDER_DDS
driver = ODBC Driver 17 for SQL Server
trusted_connection = yes
"""


class TestParseDbConfig:
    def test_success_returns_dict(self, tmp_path):
        cfg_file = tmp_path / "config.cfg"
        cfg_file.write_text(CFG_CONTENT, encoding="utf-8")
        result = utils.parse_db_config(str(cfg_file))
        assert result["server"] == "my_server"
        assert result["database"] == "ORDER_DDS"

    def test_file_not_found_raises(self):
        with pytest.raises(FileNotFoundError):
            utils.parse_db_config("/nonexistent/config.cfg")

    def test_missing_section_raises(self, tmp_path):
        cfg_file = tmp_path / "bad.cfg"
        cfg_file.write_text("[other_section]\nkey = val\n", encoding="utf-8")
        with pytest.raises(KeyError):
            utils.parse_db_config(str(cfg_file), section="sql_server")

    def test_empty_file_raises_key_error(self, tmp_path):
        cfg_file = tmp_path / "empty.cfg"
        cfg_file.write_text("", encoding="utf-8")
        with pytest.raises(KeyError):
            utils.parse_db_config(str(cfg_file))

    def test_custom_section(self, tmp_path):
        cfg_file = tmp_path / "config.cfg"
        cfg_file.write_text("[staging]\nserver = staging_srv\n", encoding="utf-8")
        result = utils.parse_db_config(str(cfg_file), section="staging")
        assert result["server"] == "staging_srv"


# ===========================================================================
# get_db_connection
# ===========================================================================

class TestGetDbConnection:
    @patch("utils.pyodbc.connect")
    def test_trusted_connection_calls_connect(self, mock_connect):
        config = {
            "server": "localhost",
            "database": "ORDER_DDS",
            "driver": "ODBC Driver 17 for SQL Server",
            "trusted_connection": "yes",
        }
        utils.get_db_connection(config)
        mock_connect.assert_called_once()
        conn_str = mock_connect.call_args[0][0]
        assert "Trusted_Connection=yes" in conn_str

    @patch("utils.pyodbc.connect")
    def test_sql_auth_uses_uid_pwd(self, mock_connect):
        config = {
            "server": "localhost",
            "database": "ORDER_DDS",
            "driver": "ODBC Driver 17 for SQL Server",
            "trusted_connection": "no",
            "username": "sa",
            "password": "secret",
        }
        utils.get_db_connection(config)
        conn_str = mock_connect.call_args[0][0]
        assert "UID=sa" in conn_str
        assert "PWD=secret" in conn_str

    @patch("utils.pyodbc.connect", side_effect=Exception("connection refused"))
    def test_connection_error_propagates(self, mock_connect):
        config = {
            "server": "bad_server",
            "database": "ORDER_DDS",
            "driver": "ODBC Driver 17 for SQL Server",
            "trusted_connection": "yes",
        }
        with pytest.raises(Exception, match="connection refused"):
            utils.get_db_connection(config)


# ===========================================================================
# execute_sql_script
# ===========================================================================

class TestExecuteSqlScript:
    def test_executes_single_batch(self):
        mock_conn = MagicMock()
        mock_cursor = MagicMock()
        mock_conn.cursor.return_value = mock_cursor
        utils.execute_sql_script(mock_conn, "SELECT 1;")
        mock_cursor.execute.assert_called_once_with("SELECT 1;")
        mock_conn.commit.assert_called_once()

    def test_executes_multiple_go_batches(self):
        mock_conn = MagicMock()
        mock_cursor = MagicMock()
        mock_conn.cursor.return_value = mock_cursor
        sql = "CREATE TABLE A (id INT)\nGO\nCREATE TABLE B (id INT)"
        utils.execute_sql_script(mock_conn, sql)
        assert mock_cursor.execute.call_count == 2

    def test_db_error_propagates(self):
        import pyodbc
        mock_conn = MagicMock()
        mock_cursor = MagicMock()
        mock_cursor.execute.side_effect = pyodbc.Error("08001", "connection error")
        mock_conn.cursor.return_value = mock_cursor
        with pytest.raises(pyodbc.Error):
            utils.execute_sql_script(mock_conn, "SELECT 1;")
