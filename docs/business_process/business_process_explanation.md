# VoltSwap Battery Swap Process

**Phase:** Phase I — Business Process Modeling  
**Course:** INSY 8311 — Database Development with PL/SQL  
**Student:** NSHIMYUMUKIZA Felicien (20251SEN197)

## Purpose

This process shows how a driver requests an EV battery swap, how VoltSwap checks the request and payment, and how the returned battery is inspected. It shows the people and system steps from arrival to completion.

The 600 stations shown by the project are generated demo records: 20 sample stations in each of Rwanda’s 30 districts. They are not verified operating locations.

## Process steps

1. **Driver arrives:** The driver presents the vehicle and customer account.
2. **Attendant scans:** The attendant records the vehicle plate and returned battery.
3. **System checks:** Oracle checks the account, station, battery model, returned battery, and available charged stock.
4. **Stock decision:** If the request is invalid or no matching charged battery is available, the system rejects and audits the request. Otherwise it reserves a battery, calculates the fee, and shows the quote.
5. **Driver approves payment:** The driver reviews the quote and approves the selected payment method.
6. **Gateway decision:** If payment is declined, the swap stops and the failure is recorded. If approved, the system records the swap and payment together and updates battery states.
7. **Attendant exchanges batteries:** The attendant replaces the returned battery with the charged battery. The driver confirms the vehicle is ready.
8. **Technician inspects:** The returned battery is checked. A passing battery goes to charging. A failed battery is moved to maintenance.

## Database actions

- **[READ]** Look up the customer, station, battery model, battery status, and stock.
- **[CREATE]** Save the swap, payment, inspection, and audit records.
- **[UPDATE]** Reserve stock and update battery status.

The database saves the approved swap and payment in one transaction. The physical battery exchange and safety inspection are real-world actions represented in this model.

## Dataset note

The GA-EVLRU data contains aggregate modeled demand values. It does not contain individual vehicle swaps or station locations. The process describes the VoltSwap project workflow; it does not claim those rows came from that dataset.

**Diagram files:** [Diagram image](business_process_diagram.png) and [print-ready PDF](business_process_diagram.pdf). The editable diagram source stays in the local project folder.
