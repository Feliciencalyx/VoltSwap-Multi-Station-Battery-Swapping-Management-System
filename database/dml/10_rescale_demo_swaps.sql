-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

/* Convert existing synthetic transaction fixtures from motorcycle-scale to
   passenger-car pack capacities. This is a fixture migration, not source data. */
ALTER SESSION SET CURRENT_SCHEMA = FELICIEN_ADMIN;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_COMPOUND_SWAPS_AUDIT DISABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_GUARD_PAYMENTS_DML DISABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

UPDATE SWAP_TRANSACTIONS sw
   SET energy_consumed_kwh = (
       SELECT ROUND(m.capacity_kwh * (100-sw.returned_soc_pct)/100,2)
         FROM BATTERIES b JOIN BATTERY_MODELS m ON m.model_id=b.model_id
        WHERE b.battery_id=sw.battery_in_id
   );
UPDATE PAYMENTS p
   SET amount_rwf = (
       SELECT ROUND(sw.energy_consumed_kwh*350,2)
         FROM SWAP_TRANSACTIONS sw WHERE sw.swap_id=p.swap_id
   );
COMMIT;

BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_COMPOUND_SWAPS_AUDIT ENABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_GUARD_PAYMENTS_DML ENABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
