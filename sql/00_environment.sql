-- Confirm the server and session settings before creating any objects.
SELECT VERSION() AS server_version, @@SESSION.sql_mode AS session_mode;