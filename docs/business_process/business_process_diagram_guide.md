# Phase I — Business Process Diagram

- **Diagram image:** [`business_process_diagram.png`](business_process_diagram.png)
- **GitHub files:** [`business_process_diagram.png`](business_process_diagram.png) and [`business_process_diagram.pdf`](business_process_diagram.pdf)
- **Editable source:** Kept in the local project folder and not included in the GitHub copy.
- **Diagram PDF:** [`business_process_diagram.pdf`](business_process_diagram.pdf)
- **Process explanation:** [`business_process_explanation.pdf`](business_process_explanation.pdf)

The provided business-process image uses five swimlanes: EV driver/fleet customer, station attendant, VoltSwap Oracle system, battery QC technician, and payment gateway. It shows request validation, charged-pack availability, payment authorization, swap recording, battery updates, inspection, and exception paths. The PNG is the source visual; the diagrams.net file wraps the same image for convenient viewing.

The stored procedure performs the transactional database steps. Physical pack exchange and technician inspection are represented as operational steps around the database commit. The diagram describes VoltSwap’s target operating process; it does not claim that the aggregate GA-EVLRU demand series contains individual swap records.
