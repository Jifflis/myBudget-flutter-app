# Currency symbols on Home

Show the selected currency's symbol on Home balances and totals. Use the stored symbol if present and look up the ISO code for existing settings with an empty symbol. If the code has no known symbol, display the code. When no currency is selected, display amounts without a currency label.

This presentation change works offline and requires no data migration. To verify, select PHP and check that Home shows ₱ on the balance and totals. Repeat with USD and EUR. Check both current and previous cycles.

Verification: All 33 existing Flutter tests passed. The symbol lookup was checked in the bundled currency data. Home was not visually checked on a device.
