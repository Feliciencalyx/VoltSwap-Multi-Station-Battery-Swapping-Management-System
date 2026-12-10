# Phase I — Business Process Diagram

**Editable diagram:** [`business_process_diagram.drawio`](business_process_diagram.drawio)  
**Build source:** [`build_business_process.py`](build_business_process.py)  
**Diagram PDF:** [`business_process_diagram.pdf`](business_process_diagram.pdf)  
**Process explanation:** [`business_process_explanation.pdf`](business_process_explanation.pdf)

The BPMN-style process uses five swimlanes: EV driver/fleet customer, station attendant, VoltSwap Oracle system, battery QC technician, and payment gateway. It covers request validation, compatible charged-pack availability, quoting and payment authorization, atomic swap/payment recording, battery-status updates, post-swap inspection, and denied/failure paths. Data access tags distinguish reads, creates, and updates; audit rows record denials and completed swaps.

The stored procedure performs the transactional database steps. Physical pack exchange and technician inspection are represented as operational steps around the database commit. The diagram describes VoltSwap’s target operating process; it does not claim that the aggregate GA-EVLRU demand series contains individual swap records.
