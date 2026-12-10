SET ECHO OFF
SET VERIFY OFF
SET DEFINE OFF
SET SERVEROUTPUT ON

PROMPT Create the restricted VoltSwap application account (password input is hidden).
SET DEFINE ON
ACCEPT voltswap_app_password CHAR PROMPT 'Enter new password for voltswap_app: ' HIDE
SET DEFINE OFF

CREATE USER voltswap_app IDENTIFIED BY "&voltswap_app_password";
UNDEFINE voltswap_app_password
GRANT CREATE SESSION TO voltswap_app;

@@grant_app_privileges.sql

PROMPT Restricted voltswap_app account created. Enter its password with DB_PASS when launching Streamlit.
