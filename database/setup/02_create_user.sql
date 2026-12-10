/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Battery Swapping Management System
  Script:       02_create_user.sql
  Description:  Creates the dedicated PDB admin user, assigns the DBA role,
                and prepares the administrative schema.
============================================================================
*/

WHENEVER SQLERROR EXIT SQL.SQLCODE;
SET ECHO OFF;
SET VERIFY OFF;

-- Re-enter the lab password for the existing PDB admin user. SQL*Plus hides
-- the value and it is not stored in this script or the repository.
ACCEPT voltswap_admin_password CHAR PROMPT 'Enter the lab password for felicien_admin: ' HIDE

-- Step 1: Switch session into our project's Pluggable Database
ALTER SESSION SET CONTAINER = b_197_felicien_voltswap_db;

-- Confirm current container
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container FROM dual;

-- Step 2: The PDB creation script already created the required PDB admin user.
-- Reset the runtime-entered lab password and confirm the required DBA role.
ALTER USER felicien_admin IDENTIFIED BY "&voltswap_admin_password";

-- Step 3: Grant the DBA role and essential session privileges
GRANT CONNECT, RESOURCE, DBA TO felicien_admin;

-- Step 4: Verification query
SELECT username, account_status, default_tablespace, created 
FROM dba_users 
WHERE username = UPPER('felicien_admin');

-- Verify granted roles
SELECT grantee, granted_role, admin_option 
FROM dba_role_privs 
WHERE grantee = UPPER('felicien_admin');
