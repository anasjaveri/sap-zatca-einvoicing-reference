# SAP S/4HANA × ZATCA Phase 2 (Fatoora) — Reference Kit

A practical reference for SAP teams connecting **SAP S/4HANA** to **ZATCA's e-invoicing platform (Fatoora)** in Saudi Arabia.
It collects the architecture, onboarding flow, per-invoice lifecycle and lessons learned from real Phase 2 projects, plus small tools for testing.

> **Disclaimer.** This is an independent, educational reference. It is not affiliated with SAP or ZATCA, contains no client code or data, and all sample data is fake. Always validate your implementation against ZATCA's current specifications and SDK, and SAP's current notes.

![Reference architecture](images/architecture.svg)

## What's inside

| Folder | Contents |
|---|---|
| [`docs/`](docs) | Architecture options, onboarding, invoice lifecycle, lessons learned, SAP notes and references |
| [`abap/`](abap) | Reference ABAP classes: QR TLV builder, ICV/PIH chain with locking, Fatoora API client |
| [`tools/python/`](tools/python) | Command-line helpers: decode a QR payload tag by tag, compute an invoice hash, initial PIH, auth header — with unit tests |
| [`samples/`](samples) | Fake simplified (B2C) invoice in UBL 2.1 with ICV, PIH and QR placeholders |
| [`images/`](images) | Diagrams used in the docs |

## Two ways to build it in SAP

1. **Standard: SAP Document and Reporting Compliance (DRC).** The eDocument framework creates the eDocument from billing / FI, and SAP's cloud integration signs it and talks to ZATCA. Start with SAP Note [**3095262**](https://me.sap.com/notes/3095262) (SAP Document Compliance Saudi Arabia: eInvoicing).
2. **Custom: Z-layer in S/4HANA + middleware.** ABAP builds the UBL XML and manages ICV/PIH; middleware (e.g. SAP Integration Suite) signs and calls the Fatoora APIs. Used where DRC is not licensed or not yet available for the release.

See [`docs/architecture.md`](docs/architecture.md) for when to choose each.

## Quick start (Python tools)

```bash
cd tools/python
python -m unittest discover -s tests -v          # run the tests
python zatca_tools.py initial-pih                 # PIH for the first invoice of an EGS unit
python zatca_tools.py hash ../../samples/simplified-invoice-sample.xml
python zatca_tools.py qr-explain <BASE64_FROM_QR> # decode a QR tag by tag
```

Requires Python 3.9+ and `lxml` for hashing (`pip install lxml`).

## The Phase 2 flow in one picture

![Life of one e-invoice](images/invoice-lifecycle.svg)

## Docs

- [Architecture options](docs/architecture.md)
- [Onboarding an EGS unit](docs/onboarding.md)
- [Lessons learned](docs/lessons-learned.md)
- [SAP notes and official references](docs/references.md)

## Contributing

Issues and pull requests are welcome — especially corrections when ZATCA or SAP publish changes.

## License

MIT — see [LICENSE](LICENSE).
