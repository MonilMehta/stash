import Foundation
import Testing
@testable import Tuck

struct DocumentEvidenceTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date? {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day))
    }

    @Test func numericDatesUseLocaleAndWarrantyUsesCalendarYears() {
        let text = "Receipt\nPurchase date: 03/04/2025\n1 year warranty"
        let us = DocumentEvidence(text: text, locale: Locale(identifier: "en_US"))
        let uk = DocumentEvidence(text: text, locale: Locale(identifier: "en_GB"))
        #expect(us.kind == .warranty)
        #expect(us.facts.purchaseDate == date(2025, 3, 4))
        #expect(uk.facts.purchaseDate == date(2025, 4, 3))
        #expect(uk.facts.expiryDate == date(2026, 4, 3))

        let leap = DocumentEvidence(text: "Purchased 2024-02-29\nWarranty: 12 months")
        #expect(leap.facts.expiryDate == date(2025, 2, 28))
    }

    @Test func printedExpiryTakesPriorityOverDuration() {
        let evidence = DocumentEvidence(
            text: "Purchased March 12, 2025\nOne year warranty\nValid until: 31 Mar 2026",
            locale: Locale(identifier: "en_US")
        )
        #expect(evidence.facts.purchaseDate == date(2025, 3, 12))
        #expect(evidence.facts.expiryDate == date(2026, 3, 31))
    }

    @Test func localizedMonthNamesAndProductHeadings() {
        let evidence = DocumentEvidence(
            text: "Wireless headphones\nPurchase date: 3 février 2025\nWarranty: one year",
            locale: Locale(identifier: "fr_FR")
        )
        #expect(evidence.facts.purchaseDate == date(2025, 2, 3))
        #expect(evidence.facts.expiryDate == date(2026, 2, 3))
        #expect(evidence.facts.merchant == nil)
        let receipt = DocumentEvidence(text: "Wireless headphones\nReceipt\nTotal 99")
        #expect(receipt.facts.merchant == nil)
    }

    @Test func datesKeepTheirDocumentRoles() {
        let passport = DocumentEvidence(text: "PASSPORT\nDOB 1991-02-12\nIssued 2021-01-02\nDate of expiry\n2031-01-02")
        #expect(passport.kind == .document)
        #expect(passport.facts.expiryDate == date(2031, 1, 2))
        #expect(passport.facts.purchaseDate == nil)

        let bill = DocumentEvidence(text: "Invoice date: 2025-05-31 Due date: 2025-06-30")
        #expect(bill.facts.purchaseDate == date(2025, 5, 31))
        #expect(bill.facts.expiryDate == date(2025, 6, 30))

        let invalid = DocumentEvidence(text: "Warranty: 2 years\nPurchase date: 2025-02-30\nExpires: 12/31")
        #expect(invalid.facts == DocumentFacts())
    }

    @Test(arguments: ["₹1,29,499.00", "Rs. 2,499", "$249.00", "1.249,50 €", "99.95 USD", "249.00"])
    func extractsPrintedTotalWithNoAddedCurrency(_ total: String) {
        let evidence = DocumentEvidence(text: """
        Northside Audio Ltd
        Receipt #1234
        Subtotal $200.00
        Tax $49.00
        Grand total
        \(total)
        Change $5.00
        """)
        #expect(evidence.kind == .receipt)
        #expect(evidence.facts.amount == total)
        #expect(evidence.facts.merchant == "Northside Audio Ltd")
    }

    @Test func rejectsUnsupportedMerchantCurrencyAmountAndDateRolesIndependently() {
        let evidence = DocumentEvidence(text: """
        Receipt
        Merchant: Croma
        Purchased: 2025-01-10
        Expires: 2026-01-10
        Total: ₹1,249.00
        """)
        let verified = evidence.verified(merchant: "croma", amount: "₹ 1,249.00",
                                         purchaseDate: "2025-01-10", expiryDate: "2026-01-10")
        #expect(verified.merchant == "Croma")
        #expect(verified.amount == "₹1,249.00")
        #expect(verified.purchaseDate == date(2025, 1, 10))
        #expect(verified.expiryDate == date(2026, 1, 10))

        let invented = evidence.verified(merchant: "Croma Plus", amount: "$1,249.00",
                                         purchaseDate: "2026-01-10", expiryDate: "2025-01-10")
        #expect(invented == DocumentFacts())
        let partial = evidence.verified(merchant: "Croma", amount: "249.00",
                                        purchaseDate: nil, expiryDate: "2027-01-10")
        #expect(partial == DocumentFacts(merchant: "Croma"))
    }

    @Test func noFactsFromSerialNumbersOrIsolatedDates() {
        let evidence = DocumentEvidence(text: "MODEL X-1078\nSerial 24900\n2023-12-18")
        #expect(evidence.kind == nil)
        #expect(evidence.facts == DocumentFacts())
    }
}
