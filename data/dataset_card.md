# Dataset Card: GA-EVLRU BSS Demand Series

## Selection and scope

VoltSwap remains a passenger-car battery-swap management project. The replacement source is the openly published **GA-EVLRU** scenario dataset, specifically its `acn/bss.csv` file. It provides a modeled hourly BSS (battery swapping station) demand series derived from EV charging datasets. It is suitable for a car/EV swap-demand simulation and demand-analysis exercise, but it is **not observed car-swap transaction data**, does not identify individual stations or vehicle classes, and must not be described as 34 stations' empirical transactions.

- Source dataset and terms: [GA-EVLRU on Hugging Face](https://huggingface.co/datasets/qingshufan/GA-EVLRU), GPL-3.0 as stated by the dataset repository.
- Upstream project and methodology: [GA-EVLRU source repository](https://github.com/qingshufan/GA-EVLRU).
- Related real-world swap demand research: Wang et al. (2023), [Transportation Research Part D, DOI 10.1016/j.trd.2023.103746](https://doi.org/10.1016/j.trd.2023.103746). This paper is context only; its raw records are not the files loaded here.
- Raw files: `data/raw/ga-evlru-acn/bss.csv` (used), `demand.csv` (retained for reproducibility, not loaded), upstream `README.md` and `LICENSE.md`.
- `bss.csv` observation unit: one modeled hourly time point, with a demand value and timestamp components. 26,004 rows; date/time range 2018-04-25 04:08:04 through 2021-04-12 15:08:04; demand is nonnegative integer (0–40). The input includes no missing values and no duplicate rows. It spans 1,084 dates: 1,082 dates have 24 rows, with two partial days (20 and 16 rows).
- Transformation: combine year/month/day/hour/minute/second into Oracle `TIMESTAMP`; preserve the original numeric demand as `NUMBER(8,3)`; load unchanged values into `BSS_HOURLY_DEMAND`.
- `demand.csv` has 56,948 records and 8 repeated timestamps; it is retained raw and is not used for the database load.

## Boundary between source and operational fixtures

`BSS_HOURLY_DEMAND` is the source-backed, aggregate demand table. It has no station/customer/transaction keys, so it is deliberately not joined to or divided among the 34 modeled Kigali stations. The 34-station inventory, customer profiles, and swap examples in the operational schema are **project demonstration fixtures**, not observations from GA-EVLRU or EMBSCS. Do not cite the old Jakarta motorcycle EMBSCS source as car evidence; its untouched files are retained under `data/raw/embscs-dataset-main/` only as historical source material.

## Reproduction

Run the standard Phase IV DDL and staging/clean/load scripts. Then load the source table with:

```powershell
$env:DB_PASS = '<your local Oracle password>'
python database/dml/load_bss_demand.py
```

The loader uses Oracle SQL*Loader and the `felicien_admin` user by default. Override `DB_USER`, `DB_HOST`, `DB_PORT`, or `DB_SERVICE` if needed. It replaces rows in `BSS_HOURLY_DEMAND` on each run and writes its temporary CSV/control artifacts under the system temp folder.
