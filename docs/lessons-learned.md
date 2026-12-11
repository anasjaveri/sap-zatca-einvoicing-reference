# Lessons learned

Collected from Phase 2 integrations across pharmaceutical and food-distribution companies, on SAP S/4HANA, with both the standard and the custom approach.

## Data and mapping

1. **Master data is the real project.** Most rejections trace back to missing or wrong master data: buyer VAT number, building number, postal code, commercial registration. Run a master-data cleansing workstream before testing.
2. **Rounding breaks totals.** SAP calculates VAT per condition or line; ZATCA checks that line, tax and document totals reconcile. Agree one rounding rule and test documents with many lines and discounts.
3. **Credit and debit notes need the original invoice.** Each note must reference the original invoice and give a reason. Make the reference mandatory in the SAP process, not optional.
4. **Seller name in Arabic.** QR TLV length is counted in bytes, not characters. Arabic names take 2 bytes per letter.

## The ICV / PIH chain

5. **Never process one EGS unit in parallel.** Parallel jobs created two invoices with the same PIH. Lock per EGS unit.
6. **Decide what a rejection does to the chain** before go-live, and document it. Recovering a broken chain in production is painful.
7. **Keep EGS units few and clear.** One unit per issuing system or branch; more units means more certificates to renew.

## Onboarding and certificates

8. **OTPs expire quickly.** Have the portal user and the technical team on the same call when onboarding.
9. **Run compliance checks for every document type** you will issue, not just invoices.
10. **Track the production CSID expiry date.** Expired certificates stop invoicing.

## Operations

11. **Clearance is in the critical path.** If the integration layer is down, standard invoices cannot be sent to buyers. Monitor it like a production system and agree a fallback process with the business.
12. **Read warnings, not just errors.** Invoices accepted with warnings still point at mapping problems that can become errors after ZATCA updates.
13. **Store the full response** with each eDocument. Auditors and support teams will ask for it.
14. **Test in simulation with real master data** before go-live, not only with clean test data.
