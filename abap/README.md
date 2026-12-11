# ABAP reference classes

| Class | Purpose |
|---|---|
| `zcl_zatca_qr_tlv` | Builds the Base64 TLV payload for the QR code (tags 1-9); lengths counted in UTF-8 bytes |
| `zcl_zatca_invoice_chain` | Reserves the next ICV/PIH per EGS unit under an enqueue lock and moves the chain after the invoice is final |
| `zcl_zatca_api_client` | Calls the Fatoora clearance / reporting APIs through an SM59 destination with the required headers |

These are reference implementations for learning, written for ABAP 7.5x on S/4HANA. They need a custom table `ZZATCA_CHAIN` and lock object `EZZATCA_CHAIN` (see the class header) and must be reviewed, adapted and tested before any productive use. Signing is intentionally not included: keep private keys in the integration layer.
