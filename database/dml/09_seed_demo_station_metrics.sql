-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

/* Generated demonstration network: 20 modeled hubs in each of Rwanda's 30 districts.
   Existing station IDs are preserved so seeded swap and battery references remain valid.
   All metrics and new station records are synthetic fixtures, not real operating sites. */
SET SERVEROUTPUT ON;
ALTER SESSION SET CONTAINER = B_197_FELICIEN_VOLTSWAP_DB;
ALTER SESSION SET CURRENT_SCHEMA = FELICIEN_ADMIN;
WHENEVER SQLERROR EXIT SQL.SQLCODE;
DELETE FROM STATION_DAILY_METRICS;
DELETE FROM STATION_DISRUPTIONS;

BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_guard_stations_dml DISABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

DECLARE
    TYPE name_list IS TABLE OF VARCHAR2(80);
    districts name_list := name_list(
        'Nyarugenge','Kicukiro','Gasabo',
        'Nyagatare','Gatsibo','Kayonza','Rwamagana','Bugesera','Ngoma','Kirehe',
        'Rulindo','Gakenke','Musanze','Burera','Gicumbi',
        'Kamonyi','Muhanga','Ruhango','Nyanza','Huye','Nyamagabe','Gisagara','Nyaruguru',
        'Nyamasheke','Rusizi','Karongi','Ngororero','Rutsiro','Rubavu','Nyabihu'
    );
    regions name_list := name_list(
        'Kigali City','Kigali City','Kigali City',
        'Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province',
        'Northern Province','Northern Province','Northern Province','Northern Province','Northern Province',
        'Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province',
        'Western Province','Western Province','Western Province','Western Province','Western Province','Western Province','Western Province'
    );
    existing_ids name_list;
    metric_no PLS_INTEGER := 0;
    station_no PLS_INTEGER := 0;
    id_value VARCHAR2(20);
    base_date DATE := DATE '2026-08-01';
BEGIN
    SELECT station_id BULK COLLECT INTO existing_ids FROM STATIONS ORDER BY station_id;

    FOR district_no IN 1..districts.COUNT LOOP
        FOR local_no IN 1..20 LOOP
            station_no := station_no + 1;
            IF station_no <= existing_ids.COUNT THEN
                id_value := existing_ids(station_no);
                UPDATE STATIONS SET station_code='RW-'||LPAD(station_no,3,'0'),
                    station_name='VoltSwap '||districts(district_no)||' Demo Station '||LPAD(local_no,2,'0'),
                    country_code='RW', admin_region=regions(district_no), district=districts(district_no),
                    total_bays=6+MOD(station_no,7), distance_to_hub_m=500+MOD(station_no*593,8500),
                    vulnerability_score=ROUND(.2+MOD(station_no*17,76)/100,3), station_status='ACTIVE'
                 WHERE station_id=id_value;
            ELSE
                id_value := 'RW_'||LPAD(station_no,3,'0');
                INSERT INTO STATIONS(station_id,station_code,station_name,country_code,admin_region,district,
                    total_bays,distance_to_hub_m,vulnerability_score,station_status)
                VALUES(id_value,'RW-'||LPAD(station_no,3,'0'),
                    'VoltSwap '||districts(district_no)||' Demo Station '||LPAD(local_no,2,'0'),
                    'RW',regions(district_no),districts(district_no),6+MOD(station_no,7),
                    500+MOD(station_no*593,8500),ROUND(.2+MOD(station_no*17,76)/100,3),'ACTIVE');
            END IF;

            FOR day_no IN 0..91 LOOP
                metric_no := metric_no + 1;
                INSERT INTO STATION_DAILY_METRICS(metric_id,station_id,operation_date,swap_throughput,
                    unique_batteries_swapped,customers_served,avg_swap_time_min,avg_soc_pct)
                VALUES(metric_no,id_value,base_date+day_no,8+MOD(station_no*7+day_no*3,25),
                    7+MOD(station_no*5+day_no*2,23),6+MOD(station_no*3+day_no*2,21),
                    2.2+MOD(station_no+day_no,55)/100,12+MOD(station_no*2+day_no,24));
            END LOOP;
            IF MOD(station_no,4)=0 THEN
                INSERT INTO STATION_DISRUPTIONS(disruption_id,station_id,month_recorded,outage_count,remarks)
                VALUES(station_no,id_value,'2026-09',1+MOD(station_no,3),'Generated demonstration outage fixture');
            END IF;
        END LOOP;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Seeded '||station_no||' generated stations across '||districts.COUNT||' Rwanda districts and '||metric_no||' station-day metrics.');
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_guard_stations_dml ENABLE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
