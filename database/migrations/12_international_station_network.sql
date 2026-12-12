-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

/* Additive upgrade for an existing VoltSwap PDB.
   Preserves existing station IDs and transaction links. Run as FELICIEN_ADMIN
   in B_197_FELICIEN_VOLTSWAP_DB. */
SET DEFINE OFF;
SET SERVEROUTPUT ON;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

CREATE TABLE COUNTRIES (
    country_code CHAR(2) CONSTRAINT nn_countries_code NOT NULL,
    country_name VARCHAR2(80) CONSTRAINT nn_countries_name NOT NULL,
    currency_code CHAR(3) CONSTRAINT nn_countries_currency NOT NULL,
    dialing_code VARCHAR2(8) CONSTRAINT nn_countries_dial NOT NULL,
    CONSTRAINT pk_countries PRIMARY KEY(country_code)
);

INSERT INTO COUNTRIES VALUES ('RW', 'Rwanda', 'RWF', '+250');
INSERT INTO COUNTRIES VALUES ('BI', 'Burundi', 'BIF', '+257');
INSERT INTO COUNTRIES VALUES ('CD', 'Democratic Republic of the Congo', 'CDF', '+243');
INSERT INTO COUNTRIES VALUES ('KE', 'Kenya', 'KES', '+254');
INSERT INTO COUNTRIES VALUES ('TZ', 'Tanzania', 'TZS', '+255');
INSERT INTO COUNTRIES VALUES ('UG', 'Uganda', 'UGX', '+256');

ALTER TABLE STATIONS ADD (country_code CHAR(2) DEFAULT 'RW' NOT NULL);
ALTER TABLE STATIONS ADD (admin_region VARCHAR2(80) DEFAULT 'Kigali City' NOT NULL);
ALTER TABLE STATIONS ADD CONSTRAINT fk_stations_countries FOREIGN KEY(country_code) REFERENCES COUNTRIES(country_code);
ALTER TABLE STATIONS DROP CONSTRAINT ck_stations_district;
COMMIT;

DECLARE
    TYPE name_list IS TABLE OF VARCHAR2(80);
    districts name_list := name_list(
        'Nyarugenge','Kicukiro','Gasabo','Nyagatare','Gatsibo','Kayonza','Rwamagana','Bugesera','Ngoma','Kirehe',
        'Rulindo','Gakenke','Musanze','Burera','Gicumbi','Kamonyi','Muhanga','Ruhango','Nyanza','Huye',
        'Nyamagabe','Gisagara','Nyaruguru','Nyamasheke','Rusizi','Karongi','Ngororero','Rutsiro','Rubavu','Nyabihu'
    );
    regions name_list := name_list(
        'Kigali City','Kigali City','Kigali City',
        'Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province','Eastern Province',
        'Northern Province','Northern Province','Northern Province','Northern Province','Northern Province',
        'Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province','Southern Province',
        'Western Province','Western Province','Western Province','Western Province','Western Province','Western Province','Western Province'
    );
    existing_ids name_list;
    station_no PLS_INTEGER := 0;
    metric_no PLS_INTEGER;
    disruption_no PLS_INTEGER;
    id_value VARCHAR2(20);
BEGIN
    SELECT station_id BULK COLLECT INTO existing_ids FROM STATIONS ORDER BY station_id;
    SELECT NVL(MAX(metric_id),0) INTO metric_no FROM STATION_DAILY_METRICS;
    SELECT NVL(MAX(disruption_id),0) INTO disruption_no FROM STATION_DISRUPTIONS;
    FOR d IN 1..districts.COUNT LOOP
        FOR n IN 1..20 LOOP
            station_no := station_no+1;
            IF station_no <= existing_ids.COUNT THEN
                id_value := existing_ids(station_no);
                UPDATE STATIONS SET station_code='RW-'||LPAD(station_no,3,'0'),
                    station_name='VoltSwap '||districts(d)||' Demo Station '||LPAD(n,2,'0'),
                    country_code='RW',admin_region=regions(d),district=districts(d)
                WHERE station_id=id_value;
            ELSE
                id_value := 'RW_'||LPAD(station_no,3,'0');
                INSERT INTO STATIONS(station_id,station_code,station_name,country_code,admin_region,district,
                    total_bays,distance_to_hub_m,vulnerability_score,station_status)
                VALUES(id_value,'RW-'||LPAD(station_no,3,'0'),
                    'VoltSwap '||districts(d)||' Demo Station '||LPAD(n,2,'0'),'RW',regions(d),districts(d),
                    6+MOD(station_no,7),500+MOD(station_no*593,8500),ROUND(.2+MOD(station_no*17,76)/100,3),'ACTIVE');
                FOR day_no IN 0..91 LOOP
                    metric_no := metric_no+1;
                    INSERT INTO STATION_DAILY_METRICS(metric_id,station_id,operation_date,swap_throughput,
                        unique_batteries_swapped,customers_served,avg_swap_time_min,avg_soc_pct)
                    VALUES(metric_no,id_value,DATE '2026-08-01'+day_no,8+MOD(station_no*7+day_no*3,25),
                        7+MOD(station_no*5+day_no*2,23),6+MOD(station_no*3+day_no*2,21),
                        2.2+MOD(station_no+day_no,55)/100,12+MOD(station_no*2+day_no,24));
                END LOOP;
                IF MOD(station_no,4)=0 THEN
                    disruption_no := disruption_no+1;
                    INSERT INTO STATION_DISRUPTIONS(disruption_id,station_id,month_recorded,outage_count,remarks)
                    VALUES(disruption_no,id_value,'2026-09',1+MOD(station_no,3),'Generated demonstration outage fixture');
                END IF;
            END IF;
        END LOOP;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Added stations to reach 20 generated demo hubs in each of 30 Rwanda districts.');
END;
/

PROMPT International country reference and Rwanda 600-station demo network are ready.
