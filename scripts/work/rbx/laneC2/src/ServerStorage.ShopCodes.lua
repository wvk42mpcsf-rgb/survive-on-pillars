-- ShopCodes (Tab, Oct 2026): redeemable codes. Server-only (ServerStorage), so players can't read the list.
-- Add a code: CODE = { cash = N } and/or { rolls = N }. Codes are case-insensitive. Each player can redeem
-- each code once (stored in their saved data as RedeemedCodes). Set active = false to retire a code.
return {
	RELEASE = { cash = 500, active = true },
}
