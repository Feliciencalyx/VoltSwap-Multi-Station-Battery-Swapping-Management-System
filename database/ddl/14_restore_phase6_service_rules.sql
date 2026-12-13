-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

/* Restore the Phase VI service rule for an existing PDB.
   Weekdays (Monday to Friday) and public holidays are blocked; other weekend
   days are allowed. Run as FELICIEN_ADMIN in the VoltSwap PDB. */
SET DEFINE OFF;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

CREATE OR REPLACE PACKAGE pkg_voltswap_security IS
    g_simulated_date DATE := NULL;
    PROCEDURE set_test_date(p_date IN DATE);
    PROCEDURE clear_test_date;
END pkg_voltswap_security;
/

CREATE OR REPLACE PACKAGE BODY pkg_voltswap_security IS
    PROCEDURE set_test_date(p_date IN DATE) IS
    BEGIN
        g_simulated_date := TRUNC(p_date);
    END set_test_date;
    PROCEDURE clear_test_date IS
    BEGIN
        g_simulated_date := NULL;
    END clear_test_date;
END pkg_voltswap_security;
/

CREATE OR REPLACE FUNCTION fn_check_dml_allowed (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    v_eval_date DATE;
    v_day_abbr VARCHAR2(10);
    v_upcoming_start DATE;
    v_upcoming_end DATE;
    v_holiday_name HOLIDAYS.holiday_name%TYPE;
    v_holiday_cnt NUMBER := 0;
BEGIN
    v_eval_date := TRUNC(NVL(p_check_date, NVL(pkg_voltswap_security.g_simulated_date, SYSDATE)));
    v_upcoming_start := TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM');
    v_upcoming_end := LAST_DAY(v_upcoming_start);

    SELECT COUNT(*), MAX(holiday_name)
      INTO v_holiday_cnt, v_holiday_name
      FROM HOLIDAYS
     WHERE holiday_date = v_eval_date
       AND is_active = 'Y'
       AND (holiday_date BETWEEN v_upcoming_start AND v_upcoming_end
            OR TRUNC(holiday_date, 'MM') = TRUNC(SYSDATE, 'MM'));

    IF v_holiday_cnt > 0 THEN
        RETURN 'DENIED: Changes are blocked on public holiday (' || v_holiday_name ||
               ' on ' || TO_CHAR(v_eval_date, 'YYYY-MM-DD') || ').';
    END IF;

    v_day_abbr := TO_CHAR(v_eval_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
    IF v_day_abbr IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED: Changes are blocked on weekdays (' || v_day_abbr || ' ' ||
               TO_CHAR(v_eval_date, 'YYYY-MM-DD') || ').';
    END IF;
    RETURN 'ALLOWED';
EXCEPTION
    WHEN OTHERS THEN
        RETURN 'DENIED: Date check failed -> ' || SQLERRM;
END fn_check_dml_allowed;
/

SHOW ERRORS PACKAGE pkg_voltswap_security;
SHOW ERRORS PACKAGE BODY pkg_voltswap_security;
SHOW ERRORS FUNCTION fn_check_dml_allowed;
PROMPT Phase VI weekday and public holiday rules restored.
