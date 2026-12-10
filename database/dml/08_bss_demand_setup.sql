-- Idempotent setup for the GA-EVLRU aggregate demand source table.
DECLARE
    n PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO n FROM user_tables WHERE table_name = 'BSS_HOURLY_DEMAND';
    IF n = 0 THEN
        EXECUTE IMMEDIATE q'~CREATE TABLE BSS_HOURLY_DEMAND (
            demand_timestamp TIMESTAMP CONSTRAINT nn_bss_demand_ts NOT NULL,
            demand_value NUMBER(8,3) CONSTRAINT nn_bss_demand_value NOT NULL,
            source_name VARCHAR2(30) DEFAULT 'GA-EVLRU-ACN' CONSTRAINT nn_bss_source NOT NULL,
            CONSTRAINT pk_bss_hourly_demand PRIMARY KEY (demand_timestamp),
            CONSTRAINT chk_bss_demand_nonnegative CHECK (demand_value >= 0)
        ) TABLESPACE voltswap_data~';
    END IF;
END;
/
GRANT SELECT ON BSS_HOURLY_DEMAND TO voltswap_app;
