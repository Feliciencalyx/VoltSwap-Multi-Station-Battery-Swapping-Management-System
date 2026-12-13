> **Historical evidence:** This saved access-control output was captured before the network expanded from 34 to 600 generated stations. The row count shown below belongs to that earlier run.

﻿
SESSION_IDENTITY
--------------------------------------------------------------------------------
PDB: B_197_FELICIEN_VOLTSWAP_DB | USER: VOLTSWAP_CLERK


PUBLIC_STATIONS_READABLE
------------------------
		      34

DELETE FROM felicien_admin.PAYMENTS
                           *
ERROR at line 1:
ORA-00942: table or view "FELICIEN_ADMIN"."PAYMENTS" does not exist
Help: https://docs.oracle.com/error-help/db/ora-00942/


INSERT INTO felicien_admin.STATIONS (station_id, station_code, station_name, district) VALUES ('BS990', 'BS990', 'Unauthorized Hub', 'Gasabo')
                           *
ERROR at line 1:
ORA-00942: table or view "FELICIEN_ADMIN"."STATIONS" does not exist
Help: https://docs.oracle.com/error-help/db/ora-00942/


