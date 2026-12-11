# Onboarding an EGS unit

![Onboarding flow](../images/onboarding.svg)

| Step | Call / action | Key details |
|---|---|---|
| 1 | Fatoora portal | The taxpayer generates an OTP for the EGS unit. It expires quickly, so generate it right before step 3. |
| 2 | Key pair + CSR | ECDSA secp256k1 key pair. The CSR carries ZATCA-specific attributes (EGS serial number, VAT number, invoice types the unit will issue, branch details). |
| 3 | `POST /compliance` | Headers `OTP`, `Accept-Version: V2`. Body `{ "csr": "<Base64 CSR>" }`. Returns the **compliance CSID** (`binarySecurityToken` + `secret`). |
| 4 | `POST /compliance/invoices` | Submit sample documents for every type the unit will issue (standard / simplified × invoice / credit note / debit note). All must pass. |
| 5 | `POST /production/csids` | Authenticated with the compliance CSID. Returns the **production CSID**. |
| 6 | Go live | Use the production CSID for `invoices/clearance/single` and `invoices/reporting/single`. |

**Authentication** for steps 4–6 and daily calls: `Authorization: Basic base64(binarySecurityToken:secret)`.

**Base URLs**

- Sandbox (developer portal): `https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal`
- Simulation: `https://gw-fatoora.zatca.gov.sa/e-invoicing/simulation`
- Production (core): `https://gw-fatoora.zatca.gov.sa/e-invoicing/core`

**Renewal.** The production CSID has an expiry date. Put the renewal date in your operations calendar and plan the renewal like a mini go-live.
