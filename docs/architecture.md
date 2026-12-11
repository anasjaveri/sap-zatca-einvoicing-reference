# Architecture options

![Reference architecture](../images/architecture.svg)

## Building blocks

| Block | Responsibility |
|---|---|
| Billing / FI document | Source of truth: customer invoice, credit note, debit note (SD billing or FI) |
| eDocument layer | Creates one eDocument per legal document, maps it to UBL 2.1 XML, tracks status |
| EGS chain | Per EGS unit: Invoice Counter Value (ICV) and Previous Invoice Hash (PIH) |
| Signing & integration | Invoice hash, ECDSA secp256k1 / XAdES signature, QR (TLV tags 1–9), calls to Fatoora |
| Fatoora APIs | Clearance (standard, B2B) and Reporting (simplified, B2C) |
| eDocument store | Signed or cleared XML and the full ZATCA response, for audit |
| Output | PDF/A-3 with the XML embedded and the QR printed |

## Option 1 — SAP Document and Reporting Compliance (standard)

- eDocuments are created automatically from billing / FI and processed in the eDocument Cockpit.
- SAP's cloud integration handles signing and the ZATCA connection.
- Onboarding (CSR, compliance CSID, compliance checks, production CSID) is driven from the SAP side.
- **Choose it when:** you are licensed for DRC and on a supported release. It reduces custom code and follows ZATCA changes through SAP notes.
- **Start with:** [SAP Note 3095262](https://me.sap.com/notes/3095262), then the notes it lists in the required sequence.

## Option 2 — Custom Z-layer + middleware

- ABAP builds the UBL XML from billing / FI and manages the EGS chain (see `abap/zcl_zatca_invoice_chain`).
- Middleware signs, builds the QR and calls the Fatoora APIs (see `abap/zcl_zatca_api_client` for the call shape).
- **Choose it when:** DRC is not available or not licensed, or the landscape already centralizes integrations in middleware.
- **Cost:** you own every ZATCA change — XML rules, API versions, certificate renewal.

## Design decisions that matter

1. **How many EGS units?** One per issuing system or branch that numbers invoices independently. Every unit has its own CSID, ICV and PIH chain.
2. **Where does signing happen?** Keep private keys in a secure store in the integration layer, never in ABAP tables or transports.
3. **Synchronous or asynchronous clearance?** Standard invoices must be cleared before the buyer receives them, so billing output must wait for clearance.
4. **Serializing the chain.** Two invoices processed in parallel for one EGS unit break the ICV/PIH chain. Lock per EGS unit or process sequentially.
5. **Environments.** Developer portal (sandbox) → simulation → core (production). Each needs its own CSIDs.
